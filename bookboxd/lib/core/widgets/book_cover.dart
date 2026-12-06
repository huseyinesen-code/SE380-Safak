import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// A book cover in the 2:3 shape of a real book. While the image loads, or
/// when there is no image, it shows a grey card with the title.
class BookCover extends StatelessWidget {
  final String title;
  final String? imageUrl;
  final VoidCallback? onTap;
  final double borderRadius;

  const BookCover({
    super.key,
    required this.title,
    this.imageUrl,
    this.onTap,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;

    // 2:3 means width / height = 2 / 3, the shape of a typical book cover.
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _TitlePlaceholder(title: title),
            if (url != null)
              CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 200),
                // Show the title card underneath while loading or on errors.
                placeholder: (context, url) => const SizedBox.shrink(),
                errorWidget: (context, url, error) => const SizedBox.shrink(),
              ),
            // On top of the image, so the ripple is visible when tapped.
            if (onTap != null)
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap),
              ),
          ],
        ),
      ),
    );
  }
}

class _TitlePlaceholder extends StatelessWidget {
  final String title;

  const _TitlePlaceholder({required this.title});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceHigh,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey 2:3 box, shown while a row of books is loading.
class BookCoverSkeleton extends StatelessWidget {
  const BookCoverSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}
