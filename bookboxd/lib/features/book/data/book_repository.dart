import '../../../core/models/book.dart';
import '../../../core/services/google_books_api.dart';
import '../../../core/services/open_library_api.dart';

/// Loads everything the details screen shows about a book.
class BookRepository {
  BookRepository(this._googleBooks, this._openLibrary);

  final GoogleBooksApi _googleBooks;
  final OpenLibraryApi _openLibrary;

  /// The full Google Books record, with gaps filled from Open Library.
  /// Throws when Google Books can't be reached; Open Library problems are
  /// ignored, because its details are only extras.
  Future<Book> loadDetails(String bookId) async {
    var book = await _googleBooks.getVolume(bookId);
    if (!_isMissingDetails(book)) {
      return book;
    }

    final info = await _openLibrary.lookup(
      isbn: book.isbn,
      title: book.title,
      authors: book.authors,
    );
    if (info == null) {
      return book;
    }

    // copyWith only replaces the fields we pass, and we only pass what's
    // missing, so Google's data always wins when it has it.
    book = book.copyWith(
      description: book.description ?? info.description,
      pageCount: book.pageCount ?? info.pageCount,
      categories: book.categories.isEmpty ? info.subjects : null,
      coverUrl: book.bestCoverUrl == null ? info.coverUrl : null,
      publishedDate: book.publishedDate ?? info.year,
    );
    return book;
  }

  static bool _isMissingDetails(Book book) =>
      book.description == null ||
      book.pageCount == null ||
      book.categories.isEmpty ||
      book.bestCoverUrl == null ||
      book.year == null;
}
