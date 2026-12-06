import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/models/book.dart';
import '../../../core/widgets/book_cover.dart';
import '../../book/presentation/book_details_screen.dart';

// The large highlighted card at the top of the Home screen.
// Tapping it opens the book's details.
class FeaturedBookCard extends StatefulWidget {
  final Book book;

  const FeaturedBookCard({super.key, required this.book});

  @override
  State<FeaturedBookCard> createState() => _FeaturedBookCardState();
}

class _FeaturedBookCardState extends State<FeaturedBookCard> {
  // Only kept in memory for now; the Will Read feature will save it.
  bool _onShelf = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final book = widget.book;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openBookDetails(context, book),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: BookCover(title: book.title, imageUrl: book.listCoverUrl),
                ),
                const SizedBox(width: 16),
                // Expanded gives the text all the width left over in the Row.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Popular right now',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        book.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.authorsText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (book.description != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          book.description!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => setState(() => _onShelf = !_onShelf),
                        icon: Icon(_onShelf ? Icons.check : Icons.add),
                        label: Text(_onShelf ? 'On your shelf' : 'Add to shelf'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey box the size of the featured card, shown while it loads.
class FeaturedBookSkeleton extends StatelessWidget {
  const FeaturedBookSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 176,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
