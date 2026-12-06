import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/book.dart';
import '../../../../core/models/book_stats.dart';
import '../../../../core/providers.dart';
import '../../../../core/utils/text_utils.dart';
import '../../../../core/widgets/star_rating.dart';
import '../../../../core/widgets/state_views.dart';
import '../../providers.dart';

/// Our users' average rating, plus the like button and comment count.
class BookStatsRow extends ConsumerWidget {
  final Book book;

  const BookStatsRow({super.key, required this.book});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final stats =
        ref.watch(bookStatsProvider(book.id)).asData?.value ?? BookStats.empty;
    final liked = ref.watch(bookLikedProvider(book.id)).asData?.value ?? false;
    final hasRatings = stats.ratingCount > 0;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StarRatingDisplay(rating: stats.averageRating, size: 20),
                  if (hasRatings)
                    Text(
                      stats.averageRating.toStringAsFixed(1),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                hasRatings
                    ? pluralize(stats.ratingCount, 'rating')
                    : 'No ratings yet',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          key: const ValueKey('like-button'),
          onPressed: () => _toggleLike(context, ref, liked),
          icon: Icon(
            liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: liked ? AppColors.primary : AppColors.textSecondary,
          ),
          label: Text(
            '${stats.likeCount}',
            style: const TextStyle(color: AppColors.text),
          ),
        ),
        // Just a counter; the comments are further down the page.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text('${stats.commentCount}'),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _toggleLike(
    BuildContext context,
    WidgetRef ref,
    bool liked,
  ) async {
    final user = ref.read(signedInUserProvider);
    if (user == null) {
      showSnack(context, 'Sign in to like books.');
      return;
    }
    try {
      await ref
          .read(interactionsRepositoryProvider)
          .setLiked(user, book.toSnapshot(), !liked);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, "Couldn't update your like. Try again.");
      }
    }
  }
}
