import 'package:flutter/material.dart';

import '../../../models/book.dart';
import 'book_card.dart';

class BookRow extends StatelessWidget {
  final String title;
  final List<Book> books;

  const BookRow({
    super.key,
    required this.title,
    required this.books,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 235,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
            ),
            itemCount: books.length,

            itemBuilder: (context, index) {
              return BookCard(book: books[index]);
            },

            separatorBuilder: (context, index) {
              return const SizedBox(width: 14);
            },
          ),
        ),
      ],
    );
  }
}