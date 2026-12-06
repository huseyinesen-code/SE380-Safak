import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/models/book.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/state_views.dart';
import 'book_card.dart';

// A section title with a horizontally scrolling row of books under it.
// Shows grey placeholders while loading and a Retry button on errors.
class BookRow extends StatelessWidget {
  final String title;
  final AsyncValue<List<Book>> books;
  final VoidCallback onRetry;

  const BookRow({
    super.key,
    required this.title,
    required this.books,
    required this.onRetry,
  });

  // Sized so the next cover peeks in, hinting that the row scrolls.
  static const double _rowHeight = 165;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        books.when(
          data: (list) => list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'No books found here right now.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : _HorizontalList(
                  itemCount: list.length,
                  itemBuilder: (context, index) => BookCard(book: list[index]),
                ),
          loading: () => _HorizontalList(
            itemCount: 6,
            itemBuilder: (context, index) => const BookCoverSkeleton(),
          ),
          error: (error, stackTrace) => ErrorRetry(onRetry: onRetry),
        ),
      ],
    );
  }
}

class _HorizontalList extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const _HorizontalList({required this.itemCount, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    // A horizontal ListView needs a fixed height. Each cover's width
    // is then worked out from this height (2:3, see BookCover).
    return SizedBox(
      height: BookRow._rowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: itemCount,
        // .builder/.separated only build the cards currently on screen.
        itemBuilder: itemBuilder,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
      ),
    );
  }
}
