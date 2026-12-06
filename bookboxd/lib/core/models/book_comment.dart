/// One comment in the `comments` collection.
class BookComment {
  final String id;
  final String uid;
  final String username;
  final String bookId;
  final String text;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const BookComment({
    required this.id,
    required this.uid,
    required this.username,
    required this.bookId,
    required this.text,
    required this.createdAt,
    this.updatedAt,
  });

  /// True when the text was changed after it was first posted.
  bool get isEdited =>
      updatedAt != null && updatedAt!.difference(createdAt).inSeconds > 5;

  BookComment copyWith({String? text, DateTime? updatedAt}) => BookComment(
    id: id,
    uid: uid,
    username: username,
    bookId: bookId,
    text: text ?? this.text,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
