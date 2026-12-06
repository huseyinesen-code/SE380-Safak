import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/book.dart';
import '../../core/providers.dart';
import '../../core/services/google_books_api.dart';
import '../book/providers.dart';

/// Home rows load 30 books and show up to this many.
const int _rowLength = 20;

/// The Popular row. Google Books has no "popular" list, so:
/// 1. once enough books are rated in our app, show the most-rated ones;
/// 2. until then, mix relevance-sorted searches in broad subjects.
final popularBooksProvider = FutureProvider<List<Book>>((ref) async {
  final mostRated = await ref
      .watch(interactionsRepositoryProvider)
      .mostRatedBooks(limit: _rowLength);
  if (mostRated.length >= 8) {
    return mostRated.map(Book.fromSnapshot).toList();
  }

  final api = ref.watch(googleBooksApiProvider);
  final pages = await Future.wait([
    api.search(const BookSearchQuery(text: 'bestseller', language: 'en')),
    api.search(const BookSearchQuery(category: 'Classics', language: 'en')),
  ]);
  return _withCoversFirst(_interleave(pages.map((p) => p.books).toList()));
});

/// One row per category on Home, e.g. categoryBooksProvider('Fantasy').
final categoryBooksProvider = FutureProvider.family<List<Book>, String>((
  ref,
  category,
) async {
  final page = await ref
      .watch(googleBooksApiProvider)
      .search(
        BookSearchQuery(category: category, language: 'en'),
        maxResults: 30,
      );
  return _withCoversFirst(page.books);
});

// [a1, a2], [b1, b2] -> [a1, b1, a2, b2], without duplicates.
List<Book> _interleave(List<List<Book>> lists) {
  final result = <Book>[];
  final seen = <String>{};
  final longest = lists.fold(0, (max, list) => list.length > max ? list.length : max);
  for (var i = 0; i < longest; i++) {
    for (final list in lists) {
      if (i < list.length && seen.add(list[i].id)) {
        result.add(list[i]);
      }
    }
  }
  return result;
}

// Books with a cover image look much better in a row, so they go first.
List<Book> _withCoversFirst(List<Book> books) {
  final withCover = books.where((b) => b.listCoverUrl != null);
  final withoutCover = books.where((b) => b.listCoverUrl == null);
  return [...withCover, ...withoutCover].take(_rowLength).toList();
}
