import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../app/theme.dart';

class BookDetailsScreen extends StatelessWidget {
  final Book book;

  const BookDetailsScreen({
    super.key,
    required this.book,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Book details'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),

              child: Image.network(
                book.coverUrl,
                width: 180,
                height: 270,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 180,
                    height: 270,
                    color: AppColors.cover,
                    child: const Icon(
                      Icons.menu_book,
                      size: 60,
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            book.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            book.author,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '${book.publishYear ?? 'Unknown year'}',
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 30),

          const Text(
            'About the book',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            book.description.isEmpty
                ? 'No description available.'
                : book.description,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}