import 'package:flutter/material.dart';

// A simple book model, with just enough fields to fill the UI.
class Book {
  final String title;
  final String author;
  final double rating; // Out of 5.
  final Color coverColor; // Stands in for a real cover image.

  const Book({
    required this.title,
    required this.author,
    required this.rating,
    required this.coverColor,
  });
}

// Made-up books to fill the UI until there is real data.
const List<Book> fakeBooks = [
  Book(
    title: 'The Last Lighthouse',
    author: 'Mara Ellison',
    rating: 4.3,
    coverColor: Color(0xFF3D5A80),
  ),
  Book(
    title: 'Paper Moons',
    author: 'Theo Nakamura',
    rating: 3.9,
    coverColor: Color(0xFF7A3E48),
  ),
  Book(
    title: 'A Quiet Kind of Storm',
    author: 'Ines Okafor',
    rating: 4.6,
    coverColor: Color(0xFF2F6B5E),
  ),
  Book(
    title: 'The Mapmaker\'s Daughter',
    author: 'Lena Whitlock',
    rating: 4.1,
    coverColor: Color(0xFF5E4A8C),
  ),
  Book(
    title: 'Salt and Static',
    author: 'Jonah Reyes',
    rating: 3.7,
    coverColor: Color(0xFF8A4B2A),
  ),
  Book(
    title: 'Midnight at the Archive',
    author: 'Priya Sandoval',
    rating: 4.8,
    coverColor: Color(0xFF34495E),
  ),
  Book(
    title: 'Small Gods of Summer',
    author: 'Callum Hart',
    rating: 4.0,
    coverColor: Color(0xFF5C6B2F),
  ),
  Book(
    title: 'The Glass Orchard',
    author: 'Noor Lindqvist',
    rating: 4.4,
    coverColor: Color(0xFF8C3D5A),
  ),
];
