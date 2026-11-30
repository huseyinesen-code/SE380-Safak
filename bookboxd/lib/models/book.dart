class Book {
  final String title;
  final String author;
  final String coverUrl;
  final String description;
  final int? publishYear;
  final String isbn;

  const Book(
      this.title, {
        this.author = '',
        this.coverUrl = '',
        this.description = '',
        this.publishYear,
        this.isbn = '',
      });
}