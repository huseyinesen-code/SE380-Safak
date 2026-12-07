import '../../../core/models/app_user.dart';
import '../../../core/models/book.dart';
import '../../../core/models/book_comment.dart';
import '../../../core/models/book_stats.dart';

/// Everything users do with a single book: ratings, likes and comments.
///
/// Two implementations: [FirestoreInteractionsRepository] (the real one)
/// and [LocalInteractionsRepository] (in memory, for tests and for running
/// the app before Firebase is set up).
abstract class InteractionsRepository {
  /// Average rating and like / comment counts of one book.
  Stream<BookStats> watchStats(String bookId);

  // Ratings: one per user per book, 1 to 5 stars.
  Stream<int?> watchMyRating(String uid, String bookId);
  Future<void> setRating(AppUser user, BookSnapshot book, int stars);
  Future<void> removeRating(AppUser user, String bookId);

  // Likes: one per user per book.
  Stream<bool> watchLiked(String uid, String bookId);
  Future<void> setLiked(AppUser user, BookSnapshot book, bool liked);

  // Comments: newest first.
  Stream<List<BookComment>> watchComments(String bookId);
  Future<void> addComment(AppUser user, BookSnapshot book, String text);
  Future<void> editComment(BookComment comment, String text);
  Future<void> deleteComment(BookComment comment);

  /// Books with the most ratings in our app, for the Popular row.
  Future<List<BookSnapshot>> mostRatedBooks({int limit = 20});
}

/// Longest comment we accept (the Firestore rules check the same limit).
const int maxCommentLength = 1000;
