import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Read-only stars for an average such as 3.6 (shows half stars).
class StarRatingDisplay extends StatelessWidget {
  final double rating; // 0 to 5.
  final double size;

  const StarRatingDisplay({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            rating >= i + 0.75
                ? Icons.star_rounded
                : rating >= i + 0.25
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: rating >= i + 0.25
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
      ],
    );
  }
}

/// Five tappable stars for giving a rating from 1 to 5.
/// [onChanged] gets the tapped star's number; tapping the star that is
/// already selected passes the same number again, so the parent can treat
/// it as "remove my rating".
class StarRatingInput extends StatelessWidget {
  final int? value; // null = not rated.
  final ValueChanged<int>? onChanged; // null = disabled.
  final double size;

  const StarRatingInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final current = value ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          IconButton(
            key: ValueKey('star-$star'),
            tooltip: '$star ${star == 1 ? 'star' : 'stars'}',
            visualDensity: VisualDensity.compact,
            iconSize: size,
            onPressed: onChanged == null ? null : () => onChanged!(star),
            icon: Icon(
              star <= current ? Icons.star_rounded : Icons.star_outline_rounded,
              color: star <= current
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}
