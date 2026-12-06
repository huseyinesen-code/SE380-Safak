import 'dart:async';

import '../../../core/models/app_user.dart';
import '../../../core/models/book.dart';
import '../../../core/models/book_comment.dart';
import '../../../core/models/book_stats.dart';
import 'interactions_repository.dart';

/// Keeps ratings, likes and comments in memory. Used in tests and when
/// Firebase isn't configured yet; everything is lost when the app closes.
class LocalInteractionsRepository implements InteractionsRepository {
  final Map<String, Map<String, int>> _ratings = {}; // bookId -> uid -> stars
  final Map<String, Set<String>> _likes = {}; // bookId -> uids
  final List<BookComment> _comments = []; // Newest first.
  final Map<String, BookSnapshot> _books = {}; // bookId -> snapshot
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextCommentId = 1;

  // Emits the current value right away, then again after every change.
  Stream<T> _watch<T>(T Function() read) {
    return Stream<T>.multi((controller) {
      controller.add(read());
      final subscription = _changes.stream.listen((_) => controller.add(read()));
      controller.onCancel = subscription.cancel;
    });
  }

  void _notify() => _changes.add(null);

  BookStats _stats(String bookId) {
    final ratings = _ratings[bookId]?.values ?? const <int>[];
    return BookStats(
      ratingSum: ratings.fold(0, (sum, stars) => sum + stars),
      ratingCount: ratings.length,
      likeCount: _likes[bookId]?.length ?? 0,
      commentCount: _comments.where((c) => c.bookId == bookId).length,
    );
  }

  @override
  Stream<BookStats> watchStats(String bookId) => _watch(() => _stats(bookId));

  @override
  Future<List<BookSnapshot>> mostRatedBooks({int limit = 20}) async {
    final ids = _ratings.keys.where((id) => _ratings[id]!.isNotEmpty).toList()
      ..sort((a, b) => _ratings[b]!.length.compareTo(_ratings[a]!.length));
    return ids.take(limit).map((id) => _books[id]).whereType<BookSnapshot>().toList();
  }

  @override
  Stream<int?> watchMyRating(String uid, String bookId) =>
      _watch(() => _ratings[bookId]?[uid]);

  @override
  Future<void> setRating(AppUser user, BookSnapshot book, int stars) async {
    if (stars < 1 || stars > 5) {
      throw ArgumentError.value(stars, 'stars', 'must be 1 to 5');
    }
    _books[book.id] = book;
    (_ratings[book.id] ??= <String, int>{})[user.uid] = stars;
    _notify();
  }

  @override
  Future<void> removeRating(AppUser user, String bookId) async {
    _ratings[bookId]?.remove(user.uid);
    _notify();
  }

  @override
  Stream<bool> watchLiked(String uid, String bookId) =>
      _watch(() => _likes[bookId]?.contains(uid) ?? false);

  @override
  Future<void> setLiked(AppUser user, BookSnapshot book, bool liked) async {
    _books[book.id] = book;
    final likes = _likes[book.id] ??= <String>{};
    if (liked) {
      likes.add(user.uid);
    } else {
      likes.remove(user.uid);
    }
    _notify();
  }

  @override
  Stream<List<BookComment>> watchComments(String bookId) => _watch(
    () => _comments.where((c) => c.bookId == bookId).toList(),
  );

  @override
  Future<void> addComment(AppUser user, BookSnapshot book, String text) async {
    _books[book.id] = book;
    final now = DateTime.now();
    _comments.insert(
      0,
      BookComment(
        id: 'local-${_nextCommentId++}',
        uid: user.uid,
        username: user.username,
        bookId: book.id,
        text: text,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _notify();
  }

  @override
  Future<void> editComment(BookComment comment, String text) async {
    final index = _comments.indexWhere((c) => c.id == comment.id);
    if (index == -1) {
      return;
    }
    _comments[index] = _comments[index].copyWith(
      text: text,
      updatedAt: DateTime.now(),
    );
    _notify();
  }

  @override
  Future<void> deleteComment(BookComment comment) async {
    _comments.removeWhere((c) => c.id == comment.id);
    _notify();
  }
}
