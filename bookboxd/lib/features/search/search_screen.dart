import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/constants.dart';
import '../../app/theme.dart';
import '../../core/models/book.dart';
import '../../core/providers.dart';
import '../../core/services/google_books_api.dart';
import '../../core/widgets/book_cover.dart';
import '../../core/widgets/state_views.dart';
import '../book/presentation/book_details_screen.dart';
import 'search_pager.dart';

// "Any" in the category and language menus.
const String _any = '';

/// Search Google Books by title, author or ISBN, with filters for
/// category, language and sort order. Results load 20 at a time.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _textController = TextEditingController();
  late final BookSearchPager _pager = BookSearchPager(
    ref.read(googleBooksApiProvider),
  );
  Timer? _debounce;

  SearchField _field = SearchField.all;
  String _category = _any;
  String _language = _any;
  SearchSort _sort = SearchSort.relevance;

  @override
  void dispose() {
    _debounce?.cancel();
    _textController.dispose();
    _pager.dispose();
    super.dispose();
  }

  // Waits until the user stops typing, so we don't call the API (and use
  // up the quota) on every keystroke.
  void _onTextChanged(String text) {
    setState(() {}); // Shows or hides the clear button.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _runSearch);
  }

  void _runSearch() {
    _debounce?.cancel();
    _pager.search(
      BookSearchQuery(
        text: _textController.text,
        field: _field,
        category: _category == _any ? null : _category,
        language: _language == _any ? null : _language,
        sort: _sort,
      ),
    );
  }

  void _clear() {
    _textController.clear();
    setState(() {});
    _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              key: const ValueKey('search-field'),
              controller: _textController,
              onChanged: _onTextChanged,
              onSubmitted: (_) => _runSearch(),
              textInputAction: TextInputAction.search,
              keyboardType: _field == SearchField.isbn
                  ? TextInputType.number
                  : TextInputType.text,
              decoration: InputDecoration(
                hintText: _hintText,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _textController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close),
                        onPressed: _clear,
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterMenu<SearchField>(
                  label: 'Search in',
                  value: _field,
                  isActive: _field != SearchField.all,
                  options: const {
                    SearchField.all: 'Everything',
                    SearchField.title: 'Title',
                    SearchField.author: 'Author',
                    SearchField.isbn: 'ISBN',
                  },
                  onSelected: (value) {
                    setState(() => _field = value);
                    _runSearch();
                  },
                ),
                _FilterMenu<String>(
                  label: 'Category',
                  value: _category,
                  isActive: _category != _any,
                  options: {
                    _any: 'Any',
                    for (final category in bookCategories) category: category,
                  },
                  onSelected: (value) {
                    setState(() => _category = value);
                    _runSearch();
                  },
                ),
                _FilterMenu<String>(
                  label: 'Language',
                  value: _language,
                  isActive: _language != _any,
                  options: {_any: 'Any', ...searchLanguages},
                  onSelected: (value) {
                    setState(() => _language = value);
                    _runSearch();
                  },
                ),
                _FilterMenu<SearchSort>(
                  label: 'Sort',
                  value: _sort,
                  isActive: _sort != SearchSort.relevance,
                  options: const {
                    SearchSort.relevance: 'Relevance',
                    SearchSort.newest: 'Newest',
                  },
                  onSelected: (value) {
                    setState(() => _sort = value);
                    _runSearch();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListenableBuilder(
              listenable: _pager,
              builder: (context, child) => _buildResults(context),
            ),
          ),
        ],
      ),
    );
  }

  String get _hintText => switch (_field) {
    SearchField.all => 'Search by title, author or ISBN',
    SearchField.title => 'Search by title',
    SearchField.author => 'Search by author',
    SearchField.isbn => 'Enter an ISBN',
  };

  Widget _buildResults(BuildContext context) {
    final books = _pager.books;

    if (_pager.query.isEmpty) {
      return const EmptyState(
        icon: Icons.menu_book_outlined,
        title: 'Find your next book',
        message: 'Search by title, author or ISBN, or just pick a category.',
      );
    }
    if (books.isEmpty) {
      if (_pager.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_pager.error != null) {
        return Center(child: ErrorRetry(onRetry: _pager.retry));
      }
      return const EmptyState(
        icon: Icons.search_off,
        title: 'No books found',
        message: 'Try other words or remove a filter.',
      );
    }

    return ListView.separated(
      key: const ValueKey('search-results'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 16),
      // One extra row at the end for the loader / "the end" / retry.
      itemCount: books.length + 1,
      separatorBuilder: (context, index) => const Divider(height: 1, indent: 88),
      itemBuilder: (context, index) {
        if (index < books.length) {
          return _SearchResultTile(book: books[index]);
        }
        return _buildFooter(context);
      },
    );
  }

  // The last row. ListView only builds it when the user has scrolled near
  // the end, which makes it the right moment to load the next page.
  Widget _buildFooter(BuildContext context) {
    if (_pager.error != null) {
      return ErrorRetry(
        message: "Couldn't load more results.",
        onRetry: _pager.retry,
      );
    }
    if (_pager.hasMore) {
      if (!_pager.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _pager.loadMore());
      }
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          "That's everything we found.",
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// A pill that shows a filter's current value and opens a menu to change it.
class _FilterMenu<T> extends StatelessWidget {
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;
  final bool isActive;

  const _FilterMenu({
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primary : AppColors.text;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<T>(
        tooltip: label,
        initialValue: value,
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final option in options.entries)
            PopupMenuItem<T>(value: option.key, child: Text(option.value)),
        ],
        child: Container(
          padding: const EdgeInsets.only(left: 14, right: 8),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.12)
                : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.outline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$label: ${options[value] ?? ''}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                ),
              ),
              Icon(Icons.arrow_drop_down, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

// One search result: cover, title, author and year.
class _SearchResultTile extends StatelessWidget {
  final Book book;

  const _SearchResultTile({required this.book});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final details = [
      book.year,
      if (book.categories.isNotEmpty) book.categories.first,
    ].whereType<String>().join(' · ');

    return InkWell(
      onTap: () => openBookDetails(context, book),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: BookCover(title: book.title, imageUrl: book.listCoverUrl),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.authorsText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      details,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
