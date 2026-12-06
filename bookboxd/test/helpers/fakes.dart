import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bookboxd/core/models/book.dart';
import 'package:bookboxd/core/providers.dart';
import 'package:bookboxd/core/services/google_books_api.dart';
import 'package:bookboxd/core/services/open_library_api.dart';
import 'package:bookboxd/main.dart';

/// 45 made-up books, enough for a few pages of search results.
/// They have no cover URLs, so tests never touch the network.
final List<Book> sampleBooks = [
  for (var i = 0; i < 45; i++)
    Book(
      id: 'book-$i',
      title: 'Book $i',
      authors: ['Author $i'],
      publishedDate: '${2000 + i}',
      description: 'A story about book $i.',
      pageCount: 100 + i,
      categories: const ['Fiction'],
    ),
];

/// Answers like the Google Books API, from [books], and records every call.
class FakeGoogleBooksApi implements GoogleBooksApi {
  FakeGoogleBooksApi({List<Book>? books}) : books = books ?? sampleBooks;

  final List<Book> books;
  final List<BookSearchQuery> searches = [];
  final List<int> startIndexes = [];

  @override
  String get apiKey => '';

  @override
  Future<BookPage> search(
    BookSearchQuery query, {
    int startIndex = 0,
    int maxResults = GoogleBooksApi.pageSize,
  }) async {
    searches.add(query);
    startIndexes.add(startIndex);
    final page = books.skip(startIndex).take(maxResults).toList();
    return BookPage(
      books: page,
      totalItems: books.length,
      rawCount: page.length,
    );
  }

  @override
  Future<Book> getVolume(String id) async =>
      books.firstWhere((book) => book.id == id);
}

/// Open Library that never knows any book.
class FakeOpenLibraryApi implements OpenLibraryApi {
  @override
  Future<OpenLibraryInfo?> lookup({
    String? isbn,
    required String title,
    List<String> authors = const [],
  }) async => null;
}

/// Wraps [child] in a ProviderScope that swaps the real APIs for fakes.
/// Firebase stays off (the default), so ratings, likes and comments use
/// the in-memory repository.
Widget withFakes(Widget child, GoogleBooksApi api) => ProviderScope(
  overrides: [
    googleBooksApiProvider.overrideWithValue(api),
    openLibraryApiProvider.overrideWithValue(FakeOpenLibraryApi()),
  ],
  child: child,
);

/// Pumps the whole app with fake APIs and waits until it has loaded.
Future<void> pumpApp(WidgetTester tester, {GoogleBooksApi? api}) async {
  await tester.pumpWidget(withFakes(const MyApp(), api ?? FakeGoogleBooksApi()));
  await tester.pumpAndSettle();
}
