/// The counters kept in `books/{bookId}`. They are updated in the same
/// transaction as every rating, like and comment, so they are always correct.
class BookStats {
  final int ratingSum;
  final int ratingCount;
  final int likeCount;
  final int commentCount;

  const BookStats({
    this.ratingSum = 0,
    this.ratingCount = 0,
    this.likeCount = 0,
    this.commentCount = 0,
  });

  static const empty = BookStats();

  /// Our users' average rating (0 when nobody has rated the book yet).
  double get averageRating => ratingCount == 0 ? 0 : ratingSum / ratingCount;

  factory BookStats.fromMap(Map<String, dynamic>? map) {
    int read(String key) => (map?[key] as num?)?.toInt() ?? 0;
    return BookStats(
      ratingSum: read('ratingSum'),
      ratingCount: read('ratingCount'),
      likeCount: read('likeCount'),
      commentCount: read('commentCount'),
    );
  }
}
