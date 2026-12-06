import '../utils/text_utils.dart';

/// The small copy of a book we store in Firestore wherever a book appears
/// (ratings, likes, comments, lists...), so those screens can show the book
/// without calling the Google Books API again.
class BookSnapshot {
  final String id; // Google Books volume ID.
  final String title;
  final List<String> authors;
  final String? coverUrl;

  const BookSnapshot({
    required this.id,
    required this.title,
    this.authors = const [],
    this.coverUrl,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'authors': authors,
    'coverUrl': coverUrl,
  };

  factory BookSnapshot.fromMap(Map<String, dynamic> map) => BookSnapshot(
    id: map['id'] as String? ?? '',
    title: map['title'] as String? ?? '',
    authors: stringList(map['authors']),
    coverUrl: map['coverUrl'] as String?,
  );
}

/// A book as the app shows it. Comes from the Google Books API, with
/// missing details filled in from Open Library on the details screen.
class Book {
  final String id; // Google Books volume ID.
  final String title;
  final String? subtitle;
  final List<String> authors;
  final String? publisher;
  final String? publishedDate; // "2005", "2005-06" or "2005-06-14".
  final String? description; // Plain text, HTML already removed.
  final int? pageCount;
  final List<String> categories;
  final String? thumbnailUrl; // Small cover, good for lists.
  final String? coverUrl; // Large cover, good for the details screen.
  final String? language; // ISO code, e.g. "en".
  final String? isbn13;
  final String? isbn10;

  const Book({
    required this.id,
    required this.title,
    this.subtitle,
    this.authors = const [],
    this.publisher,
    this.publishedDate,
    this.description,
    this.pageCount,
    this.categories = const [],
    this.thumbnailUrl,
    this.coverUrl,
    this.language,
    this.isbn13,
    this.isbn10,
  });

  /// Reads one item of the Google Books `volumes` response.
  factory Book.fromGoogleVolume(Map<String, dynamic> json) {
    final info = asStringMap(json['volumeInfo']);
    final images = asStringMap(info['imageLinks']);

    String? isbn13;
    String? isbn10;
    final identifiers = info['industryIdentifiers'];
    if (identifiers is List) {
      for (final entry in identifiers) {
        if (entry is! Map) {
          continue;
        }
        final value = entry['identifier'];
        if (value is! String) {
          continue;
        }
        if (entry['type'] == 'ISBN_13') {
          isbn13 = value;
        } else if (entry['type'] == 'ISBN_10') {
          isbn10 = value;
        }
      }
    }

    final description = info['description'] as String?;
    final pageCount = (info['pageCount'] as num?)?.toInt();

    return Book(
      id: json['id'] as String? ?? '',
      title: (info['title'] as String? ?? '').trim(),
      subtitle: info['subtitle'] as String?,
      authors: stringList(info['authors']),
      publisher: info['publisher'] as String?,
      publishedDate: info['publishedDate'] as String?,
      description: description == null ? null : htmlToPlainText(description),
      // Google sometimes sends 0 when it doesn't know the page count.
      pageCount: (pageCount == null || pageCount <= 0) ? null : pageCount,
      categories: splitCategories(info['categories']),
      thumbnailUrl: secureImageUrl(
        images['thumbnail'] ?? images['smallThumbnail'],
      ),
      coverUrl: secureImageUrl(
        images['large'] ?? images['medium'] ?? images['small'],
      ),
      language: info['language'] as String?,
      isbn13: isbn13,
      isbn10: isbn10,
    );
  }

  /// A book that only has the snapshot fields, e.g. one loaded from Firestore.
  factory Book.fromSnapshot(BookSnapshot snapshot) => Book(
    id: snapshot.id,
    title: snapshot.title,
    authors: snapshot.authors,
    thumbnailUrl: snapshot.coverUrl,
  );

  String get authorsText =>
      authors.isEmpty ? 'Unknown author' : authors.join(', ');

  /// Just the year, e.g. "2005" from "2005-06-14".
  String? get year {
    final match = RegExp(r'\d{4}').firstMatch(publishedDate ?? '');
    return match?.group(0);
  }

  String? get isbn => isbn13 ?? isbn10;

  /// The sharpest cover we have.
  String? get bestCoverUrl => coverUrl ?? thumbnailUrl;

  /// The smallest cover we have, for rows and lists.
  String? get listCoverUrl => thumbnailUrl ?? coverUrl;

  BookSnapshot toSnapshot() => BookSnapshot(
    id: id,
    title: title,
    authors: authors,
    coverUrl: listCoverUrl,
  );

  Book copyWith({
    String? title,
    String? subtitle,
    List<String>? authors,
    String? publisher,
    String? publishedDate,
    String? description,
    int? pageCount,
    List<String>? categories,
    String? thumbnailUrl,
    String? coverUrl,
    String? language,
    String? isbn13,
    String? isbn10,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      authors: authors ?? this.authors,
      publisher: publisher ?? this.publisher,
      publishedDate: publishedDate ?? this.publishedDate,
      description: description ?? this.description,
      pageCount: pageCount ?? this.pageCount,
      categories: categories ?? this.categories,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      language: language ?? this.language,
      isbn13: isbn13 ?? this.isbn13,
      isbn10: isbn10 ?? this.isbn10,
    );
  }

  /// Keeps this book's fields and fills any gaps from [other].
  Book mergedWith(Book other) {
    return Book(
      id: id,
      title: title.isNotEmpty ? title : other.title,
      subtitle: subtitle ?? other.subtitle,
      authors: authors.isNotEmpty ? authors : other.authors,
      publisher: publisher ?? other.publisher,
      publishedDate: publishedDate ?? other.publishedDate,
      description: description ?? other.description,
      pageCount: pageCount ?? other.pageCount,
      categories: categories.isNotEmpty ? categories : other.categories,
      thumbnailUrl: thumbnailUrl ?? other.thumbnailUrl,
      coverUrl: coverUrl ?? other.coverUrl,
      language: language ?? other.language,
      isbn13: isbn13 ?? other.isbn13,
      isbn10: isbn10 ?? other.isbn10,
    );
  }
}
