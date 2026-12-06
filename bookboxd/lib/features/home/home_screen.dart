import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/constants.dart';
import '../../app/theme.dart';
import 'providers.dart';
import 'widgets/book_row.dart';
import 'widgets/featured_book_card.dart';

// All books on Home come from the Google Books API (see providers.dart).
// Pull down to reload them.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final popular = ref.watch(popularBooksProvider);

    // SafeArea keeps content out of the phone's status bar and notch.
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          // Lets pull-to-refresh work even when the list is short.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            const _Header(),
            const SizedBox(height: 20),
            popular.when(
              data: (books) => books.isEmpty
                  ? const SizedBox.shrink()
                  : FeaturedBookCard(book: books.first),
              loading: () => const FeaturedBookSkeleton(),
              // The Popular row below shows the error and a Retry button.
              error: (error, stackTrace) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Discover',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            BookRow(
              title: 'Popular now',
              // The featured book is already shown above, so skip it here.
              books: popular.whenData((books) => books.skip(1).toList()),
              onRetry: () => ref.invalidate(popularBooksProvider),
            ),
            for (final category in homeCategories) ...[
              const SizedBox(height: 24),
              BookRow(
                title: category,
                books: ref.watch(categoryBooksProvider(category)),
                onRetry: () => ref.invalidate(categoryBooksProvider(category)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(popularBooksProvider);
    ref.invalidate(categoryBooksProvider);
    try {
      await ref.read(popularBooksProvider.future);
    } catch (_) {
      // The rows show their own errors.
    }
  }
}

// The app name and tagline, with a placeholder profile picture on the right.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appName,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'What are you reading next?',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surface,
            child: Icon(Icons.person_outline, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
