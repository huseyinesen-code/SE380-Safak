import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/constants.dart';
import '../../../app/theme.dart';
import '../../../core/models/book.dart';
import '../../../core/widgets/book_cover.dart';
import '../../../core/widgets/state_views.dart';
import '../providers.dart';
import 'widgets/book_stats_row.dart';
import 'widgets/comments_section.dart';
import 'widgets/rating_section.dart';

/// Opens the details page of [book] on top of the current screen.
void openBookDetails(BuildContext context, Book book) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (context) => BookDetailsScreen(book: book)),
  );
}

/// The hub for a single book: cover, details, rating, likes and comments.
class BookDetailsScreen extends ConsumerWidget {
  /// What we already know about the book (e.g. from a search result).
  /// It is shown right away while the full details load.
  final Book book;

  const BookDetailsScreen({super.key, required this.book});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(bookDetailsProvider(book.id));
    final shown = details.asData?.value.mergedWith(book) ?? book;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: _CoverHeader(book: shown),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList.list(
              children: [
                _TitleBlock(book: shown),
                if (details.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                if (details.hasError && !details.isLoading)
                  ErrorRetry(
                    message: "Couldn't load all the details.",
                    onRetry: () => ref.invalidate(bookDetailsProvider(book.id)),
                  ),
                const SizedBox(height: 16),
                BookStatsRow(book: shown),
                const Divider(height: 32),
                RatingSection(book: shown),
                const Divider(height: 32),
                if (shown.categories.isNotEmpty) ...[
                  _Categories(categories: shown.categories),
                  const SizedBox(height: 16),
                ],
                _Description(text: shown.description),
                const SizedBox(height: 16),
                _InfoTable(book: shown),
                const Divider(height: 32),
                CommentsSection(book: shown),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// The cover on top of a blurred, darkened copy of itself.
class _CoverHeader extends StatelessWidget {
  final Book book;

  const _CoverHeader({required this.book});

  @override
  Widget build(BuildContext context) {
    final url = book.bestCoverUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url != null)
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) =>
                  const ColoredBox(color: AppColors.surface),
            ),
          )
        else
          const ColoredBox(color: AppColors.surface),
        // Fades into the page background so the text below stays readable.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), AppColors.background],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SizedBox(
              height: 180,
              child: BookCover(
                title: book.title,
                imageUrl: url,
                borderRadius: 8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TitleBlock extends StatelessWidget {
  final Book book;

  const _TitleBlock({required this.book});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = [
      book.year,
      if (book.pageCount != null) '${book.pageCount} pages',
      if (book.language != null)
        searchLanguages[book.language] ?? book.language!.toUpperCase(),
    ].whereType<String>().join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          book.title,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        if (book.subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            book.subtitle!,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          book.authorsText,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium,
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            meta,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _Categories extends StatelessWidget {
  final List<String> categories;

  const _Categories({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final category in categories)
          Chip(
            label: Text(category),
            visualDensity: VisualDensity.compact,
            backgroundColor: AppColors.surfaceHigh,
            side: BorderSide.none,
          ),
      ],
    );
  }
}

// The description, folded to a few lines with a "Read more" button.
class _Description extends StatefulWidget {
  final String? text;

  const _Description({required this.text});

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = widget.text;

    if (text == null || text.isEmpty) {
      return Text(
        'No description available.',
        style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
      );
    }

    final isLong = text.length > 280;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: _expanded || !isLong ? null : 6,
          overflow: _expanded || !isLong ? null : TextOverflow.ellipsis,
          style: textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        if (isLong)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Show less' : 'Read more'),
          ),
      ],
    );
  }
}

class _InfoTable extends StatelessWidget {
  final Book book;

  const _InfoTable({required this.book});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rows = <(String, String?)>[
      ('Publisher', book.publisher),
      ('Published', book.publishedDate),
      ('Pages', book.pageCount?.toString()),
      ('ISBN', book.isbn),
    ].where((row) => row.$2 != null && row.$2!.isNotEmpty).toList();

    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(child: Text(value!, style: textTheme.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
