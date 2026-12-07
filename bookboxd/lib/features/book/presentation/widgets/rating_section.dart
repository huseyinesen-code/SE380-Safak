import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/app_user.dart';
import '../../../../core/models/book.dart';
import '../../../../core/providers.dart';
import '../../../../core/widgets/star_rating.dart';
import '../../../../core/widgets/state_views.dart';
import '../../providers.dart';

// What each number of stars means, shown under the stars.
const _ratingLabels = [
  "Didn't like it",
  'It was OK',
  'Liked it',
  'Really liked it',
  'It was amazing',
];

/// The signed-in user's own 1–5 star rating: give, change or remove it.
class RatingSection extends ConsumerWidget {
  final Book book;

  const RatingSection({super.key, required this.book});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(signedInUserProvider);
    final myRating = ref.watch(myRatingProvider(book.id)).asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your rating',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        if (user == null)
          Text(
            'Sign in to rate this book.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else ...[
          StarRatingInput(
            value: myRating,
            onChanged: (stars) => _onStarTapped(context, ref, user, stars, myRating),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  myRating == null
                      ? 'Tap a star to rate'
                      : _ratingLabels[myRating - 1],
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (myRating != null)
                TextButton(
                  key: const ValueKey('remove-rating'),
                  onPressed: () => _remove(context, ref, user),
                  child: const Text('Remove rating'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  // Tapping the star that is already selected removes the rating.
  Future<void> _onStarTapped(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
    int stars,
    int? current,
  ) async {
    if (stars == current) {
      return _remove(context, ref, user);
    }
    try {
      await ref
          .read(interactionsRepositoryProvider)
          .setRating(user, book.toSnapshot(), stars);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, "Couldn't save your rating. Try again.");
      }
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, AppUser user) async {
    try {
      await ref.read(interactionsRepositoryProvider).removeRating(user, book.id);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, "Couldn't remove your rating. Try again.");
      }
    }
  }
}
