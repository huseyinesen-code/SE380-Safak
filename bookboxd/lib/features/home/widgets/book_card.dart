import 'package:flutter/material.dart';

import '../../../core/models/book.dart';
import '../../../core/widgets/book_cover.dart';
import '../../book/presentation/book_details_screen.dart';

// A book's cover in a Home row. Tapping it opens the book's details.
class BookCard extends StatelessWidget {
  final Book book;

  const BookCard({
    super.key,
    required this.book,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${book.title} by ${book.authorsText}',
      button: true,
      child: BookCover(
        title: book.title,
        imageUrl: book.listCoverUrl,
        onTap: () => openBookDetails(context, book),
      ),
    );
  }
}