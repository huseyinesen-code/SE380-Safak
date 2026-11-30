import 'package:flutter/material.dart';

import '../../app/constants.dart';
import '../../app/theme.dart';
import '../book_details/book_details_screen.dart';
import 'fake_books.dart';
import 'widgets/book_row.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final featuredBook = fakeBooks.first;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
            ),

            child: Row(
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),

                const SizedBox(width: 10),

                const Text(
                  '$appName.',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),

                const Spacer(),

                const CircleAvatar(
                  backgroundColor: AppColors.surface,
                  child: Icon(Icons.person_outline),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR NEXT STORY STARTS HERE',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),

                SizedBox(height: 8),

                Text(
                  'Discover books',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Find your next favorite book.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: 20,
            ),
            padding: const EdgeInsets.all(18),

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF443129),
                  AppColors.surface,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),

            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FEATURED BOOK',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        featuredBook.title,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        featuredBook.author,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        featuredBook.description,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const SizedBox(height: 14),

                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  BookDetailsScreen(
                                    book: featuredBook,
                                  ),
                            ),
                          );
                        },

                        child: const Text('Explore book'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    featuredBook.coverUrl,
                    width: 100,
                    height: 150,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        width: 100,
                        height: 150,
                        child: Icon(Icons.menu_book),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          BookRow(
            title: 'Popular books',
            books: fakeBooks,
          ),

          const SizedBox(height: 20),

          BookRow(
            title: 'Classic literature',
            books: fakeBooks.take(5).toList(),
          ),

          const SizedBox(height: 20),

          BookRow(
            title: 'Explore more',
            books: fakeBooks.reversed.toList(),
          ),
        ],
      ),
    );
  }
}