import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/app_user.dart';
import '../../../core/models/book.dart';
import '../../../core/models/book_comment.dart';
import '../../../core/models/book_stats.dart';
import 'interactions_repository.dart';

/// Stores ratings, likes and comments in Cloud Firestore.
///
/// Collections (see PLAN data model):
///   books/{bookId}              book snapshot + ratingSum, ratingCount,
///                               likeCount, commentCount
///   ratings/{uid}_{bookId}      one rating per user per book
///   bookLikes/{uid}_{bookId}    one like per user per book
///   comments/{autoId}           uid, username, bookId, text, dates
///
/// Every change updates the counters in books/{bookId} in the same
/// transaction or batch, so averages and counts never drift.
class FirestoreInteractionsRepository implements InteractionsRepository {
  FirestoreInteractionsRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _books =>
      _db.collection('books');
  CollectionReference<Map<String, dynamic>> get _ratings =>
      _db.collection('ratings');
  CollectionReference<Map<String, dynamic>> get _likes =>
      _db.collection('bookLikes');
  CollectionReference<Map<String, dynamic>> get _comments =>
      _db.collection('comments');

  static String _userBookId(String uid, String bookId) => '${uid}_$bookId';

  // ---------------------------------------------------------------- stats

  @override
  Stream<BookStats> watchStats(String bookId) {
    return _books
        .doc(bookId)
        .snapshots()
        .map((doc) => BookStats.fromMap(doc.data()));
  }

  @override
  Future<List<BookSnapshot>> mostRatedBooks({int limit = 20}) async {
    try {
      final query = await _books
          .orderBy('ratingCount', descending: true)
          .limit(limit)
          .get();
      return query.docs
          .where((doc) => ((doc.data()['ratingCount'] as num?) ?? 0) > 0)
          .map((doc) => doc.data()['book'])
          .whereType<Map>()
          .map((map) => BookSnapshot.fromMap(map.cast<String, dynamic>()))
          .where((book) => book.id.isNotEmpty)
          .toList();
    } on FirebaseException {
      // Not allowed or offline: Home falls back to the Google Books API.
      return const [];
    }
  }

  // -------------------------------------------------------------- ratings

  @override
  Stream<int?> watchMyRating(String uid, String bookId) {
    return _ratings
        .doc(_userBookId(uid, bookId))
        .snapshots()
        .map((doc) => (doc.data()?['stars'] as num?)?.toInt());
  }

  @override
  Future<void> setRating(AppUser user, BookSnapshot book, int stars) async {
    if (stars < 1 || stars > 5) {
      throw ArgumentError.value(stars, 'stars', 'must be 1 to 5');
    }
    final ratingRef = _ratings.doc(_userBookId(user.uid, book.id));
    final bookRef = _books.doc(book.id);

    await _db.runTransaction<void>((transaction) async {
      final existing = await transaction.get(ratingRef);
      final oldStars = (existing.data()?['stars'] as num?)?.toInt();
      if (oldStars == stars) {
        return;
      }

      transaction.set(ratingRef, {
        'uid': user.uid,
        'bookId': book.id,
        'book': book.toMap(),
        'stars': stars,
        if (oldStars == null) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // A changed rating moves the sum but not the count.
      transaction.set(bookRef, {
        'book': book.toMap(),
        'ratingSum': FieldValue.increment(stars - (oldStars ?? 0)),
        'ratingCount': FieldValue.increment(oldStars == null ? 1 : 0),
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<void> removeRating(AppUser user, String bookId) async {
    final ratingRef = _ratings.doc(_userBookId(user.uid, bookId));
    final bookRef = _books.doc(bookId);

    await _db.runTransaction<void>((transaction) async {
      final existing = await transaction.get(ratingRef);
      final oldStars = (existing.data()?['stars'] as num?)?.toInt();
      if (oldStars == null) {
        return;
      }
      transaction.delete(ratingRef);
      transaction.set(bookRef, {
        'ratingSum': FieldValue.increment(-oldStars),
        'ratingCount': FieldValue.increment(-1),
      }, SetOptions(merge: true));
    });
  }

  // ---------------------------------------------------------------- likes

  @override
  Stream<bool> watchLiked(String uid, String bookId) {
    return _likes
        .doc(_userBookId(uid, bookId))
        .snapshots()
        .map((doc) => doc.exists);
  }

  @override
  Future<void> setLiked(AppUser user, BookSnapshot book, bool liked) async {
    final likeRef = _likes.doc(_userBookId(user.uid, book.id));
    final bookRef = _books.doc(book.id);

    await _db.runTransaction<void>((transaction) async {
      final existing = await transaction.get(likeRef);
      if (existing.exists == liked) {
        return; // Already in the state we want.
      }
      if (liked) {
        transaction.set(likeRef, {
          'uid': user.uid,
          'bookId': book.id,
          'book': book.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.delete(likeRef);
      }
      transaction.set(bookRef, {
        'book': book.toMap(),
        'likeCount': FieldValue.increment(liked ? 1 : -1),
      }, SetOptions(merge: true));
    });
  }

  // ------------------------------------------------------------- comments

  @override
  Stream<List<BookComment>> watchComments(String bookId) {
    // Needs the composite index in firestore.indexes.json
    // (bookId ascending, createdAt descending).
    return _comments
        .where('bookId', isEqualTo: bookId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((query) => query.docs.map(_commentFromDoc).toList());
  }

  @override
  Future<void> addComment(AppUser user, BookSnapshot book, String text) {
    final commentRef = _comments.doc(); // New auto ID.
    final batch = _db.batch()
      ..set(commentRef, {
        'uid': user.uid,
        'username': user.username,
        'bookId': book.id,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(_books.doc(book.id), {
        'book': book.toMap(),
        'commentCount': FieldValue.increment(1),
      }, SetOptions(merge: true));
    return batch.commit();
  }

  @override
  Future<void> editComment(BookComment comment, String text) {
    return _comments.doc(comment.id).update({
      'text': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteComment(BookComment comment) {
    final batch = _db.batch()
      ..delete(_comments.doc(comment.id))
      ..set(_books.doc(comment.bookId), {
        'commentCount': FieldValue.increment(-1),
      }, SetOptions(merge: true));
    return batch.commit();
  }

  static BookComment _commentFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    // Server timestamps are null for a moment while a new comment is
    // still being sent, so fall back to "now".
    final createdAt = _toDate(data['createdAt']) ?? DateTime.now();
    return BookComment(
      id: doc.id,
      uid: data['uid'] as String? ?? '',
      username: data['username'] as String? ?? 'Reader',
      bookId: data['bookId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: _toDate(data['updatedAt']),
    );
  }

  static DateTime? _toDate(Object? value) =>
      value is Timestamp ? value.toDate() : null;
}
