import 'package:flutter/foundation.dart';

import '../../core/models/book.dart';
import '../../core/services/google_books_api.dart';

/// Runs a search and loads its results page by page (20 at a time).
///
/// Widgets listen to it (it's a ChangeNotifier) and call [loadMore] when
/// the user scrolls near the end of the list.
class BookSearchPager extends ChangeNotifier {
  BookSearchPager(this._api);

  final GoogleBooksApi _api;

  BookSearchQuery _query = const BookSearchQuery();
  final List<Book> _books = [];
  final Set<String> _seenIds = {}; // Google sometimes repeats a book.
  int _nextIndex = 0;
  bool _hasMore = false;
  bool _isLoading = false;
  Object? _error;
  bool _disposed = false;

  // Goes up with every new search, so late answers to an old search
  // (e.g. the user kept typing) are thrown away.
  int _generation = 0;

  BookSearchQuery get query => _query;
  List<Book> get books => List.unmodifiable(_books);
  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  Object? get error => _error;

  /// Starts a new search from the first page.
  Future<void> search(BookSearchQuery query) async {
    _generation++;
    _query = query;
    _books.clear();
    _seenIds.clear();
    _nextIndex = 0;
    _hasMore = false;
    _isLoading = false;
    _error = null;

    if (query.isEmpty) {
      _notify();
      return;
    }
    await _loadPage();
  }

  /// Loads the next page, if there is one and nothing is loading yet.
  Future<void> loadMore() async {
    if (_isLoading || !_hasMore || _error != null || _query.isEmpty) {
      return;
    }
    await _loadPage();
  }

  /// Tries the page that failed again.
  Future<void> retry() async {
    if (_isLoading || _query.isEmpty) {
      return;
    }
    await _loadPage();
  }

  Future<void> _loadPage() async {
    final generation = _generation;
    _isLoading = true;
    _error = null;
    _notify();

    try {
      final page = await _api.search(_query, startIndex: _nextIndex);
      if (generation != _generation) {
        return; // A newer search has started.
      }
      _nextIndex += GoogleBooksApi.pageSize;
      for (final book in page.books) {
        if (_seenIds.add(book.id)) {
          _books.add(book);
        }
      }
      // Google's total is only an estimate, so also stop on an empty page.
      _hasMore = page.rawCount > 0 && _nextIndex < page.totalItems;
    } catch (error) {
      if (generation != _generation) {
        return;
      }
      _error = error;
    }

    _isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
