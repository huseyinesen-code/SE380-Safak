import 'package:dio/dio.dart';

import '../models/book.dart';

/// Which part of a book the search text should match.
enum SearchField { all, title, author, isbn }

/// Google Books' two sort orders. The names are the API's `orderBy` values.
enum SearchSort { relevance, newest }

/// Everything a search needs: the text plus the filters.
class BookSearchQuery {
  final String text;
  final SearchField field;
  final String? category; // e.g. "Science Fiction"; null means any.
  final String? language; // ISO code for `langRestrict`; null means any.
  final SearchSort sort;

  const BookSearchQuery({
    this.text = '',
    this.field = SearchField.all,
    this.category,
    this.language,
    this.sort = SearchSort.relevance,
  });

  /// Nothing to search for: no text and no category.
  bool get isEmpty => text.trim().isEmpty && category == null;

  /// Builds Google Books' `q` parameter,
  /// e.g. `intitle:dune inauthor:herbert subject:"science fiction"`.
  String toQ() {
    final parts = <String>[];
    final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isNotEmpty) {
      switch (field) {
        case SearchField.all:
          parts.addAll(words);
        case SearchField.title:
          parts.addAll(words.map((w) => 'intitle:$w'));
        case SearchField.author:
          parts.addAll(words.map((w) => 'inauthor:$w'));
        case SearchField.isbn:
          parts.add('isbn:${text.replaceAll(RegExp(r'[^0-9Xx]'), '')}');
      }
    }
    if (category != null) {
      parts.add(subjectQuery(category!));
    }
    return parts.join(' ');
  }
}

/// `subject:fiction`, or `subject:"science fiction"` for several words.
String subjectQuery(String category) {
  final subject = category.toLowerCase();
  return subject.contains(' ') ? 'subject:"$subject"' : 'subject:$subject';
}

/// One page of search results.
class BookPage {
  final List<Book> books; // Only the usable ones (with an ID and a title).
  final int totalItems; // Google's estimate of all matches.
  final int rawCount; // How many items Google sent before we filtered.

  const BookPage({
    required this.books,
    required this.totalItems,
    required this.rawCount,
  });
}

/// Talks to the Google Books API: search and single-volume details.
/// Docs: https://developers.google.com/books/docs/v1/using
class GoogleBooksApi {
  GoogleBooksApi(this._dio, {this.apiKey = ''});

  final Dio _dio;
  final String apiKey;

  static const _baseUrl = 'https://www.googleapis.com/books/v1';
  static const pageSize = 20;

  Future<BookPage> search(
    BookSearchQuery query, {
    int startIndex = 0,
    int maxResults = pageSize,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/volumes',
      queryParameters: {
        'q': query.toQ(),
        'startIndex': startIndex,
        'maxResults': maxResults, // The API allows at most 40.
        'orderBy': query.sort.name,
        'printType': 'books', // No magazines.
        if (query.language != null) 'langRestrict': query.language,
        if (apiKey.isNotEmpty) 'key': apiKey,
      },
    );

    final data = response.data ?? const <String, dynamic>{};
    final items = data['items'] is List ? data['items'] as List : const [];
    final books = items
        .whereType<Map>()
        .map((item) => Book.fromGoogleVolume(item.cast<String, dynamic>()))
        // Skip entries we can't show properly.
        .where((book) => book.id.isNotEmpty && book.title.isNotEmpty)
        .toList();

    return BookPage(
      books: books,
      totalItems: (data['totalItems'] as num?)?.toInt() ?? 0,
      rawCount: items.length,
    );
  }

  /// The full record of one book, with the complete description and
  /// larger cover images than search results have.
  Future<Book> getVolume(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_baseUrl/volumes/$id',
      queryParameters: {if (apiKey.isNotEmpty) 'key': apiKey},
    );
    return Book.fromGoogleVolume(response.data ?? const <String, dynamic>{});
  }
}
