import 'package:dio/dio.dart';

import '../utils/text_utils.dart';

/// The details Open Library could tell us about a book.
class OpenLibraryInfo {
  final String? description;
  final int? pageCount;
  final List<String> subjects;
  final String? coverUrl;
  final String? year;

  const OpenLibraryInfo({
    this.description,
    this.pageCount,
    this.subjects = const [],
    this.coverUrl,
    this.year,
  });
}

/// Open Library is free and needs no key. We only use it to fill in
/// details Google Books is missing (cover, page count, categories...).
/// Docs: https://openlibrary.org/developers/api
class OpenLibraryApi {
  OpenLibraryApi(this._dio);

  final Dio _dio;

  static const _baseUrl = 'https://openlibrary.org';

  /// Finds the book by ISBN when we have one (exact), otherwise by title
  /// and author. Returns null when Open Library doesn't know the book.
  /// Never throws: missing extras shouldn't break the details screen.
  Future<OpenLibraryInfo?> lookup({
    String? isbn,
    required String title,
    List<String> authors = const [],
  }) async {
    String? workKey;
    int? pageCount;
    int? coverId;
    String? year;

    if (isbn != null) {
      final edition = await _getJson('$_baseUrl/isbn/$isbn.json');
      if (edition != null) {
        pageCount = (edition['number_of_pages'] as num?)?.toInt();
        coverId = _firstCoverId(edition['covers']);
        year = _year(edition['publish_date']);
        final works = edition['works'];
        if (works is List && works.isNotEmpty && works.first is Map) {
          workKey = (works.first as Map)['key'] as String?;
        }
      }
    }

    if (workKey == null && title.isNotEmpty) {
      final result = await _getJson('$_baseUrl/search.json', {
        'title': title,
        if (authors.isNotEmpty) 'author': authors.first,
        'limit': 1,
        'fields': 'key,cover_i,number_of_pages_median,first_publish_year',
      });
      final docs = result?['docs'];
      if (docs is List && docs.isNotEmpty && docs.first is Map) {
        final doc = asStringMap(docs.first);
        workKey = doc['key'] as String?;
        pageCount ??= (doc['number_of_pages_median'] as num?)?.toInt();
        coverId ??= _positive((doc['cover_i'] as num?)?.toInt());
        year ??= (doc['first_publish_year'] as num?)?.toString();
      }
    }

    if (workKey == null && pageCount == null && coverId == null) {
      return null;
    }

    // The "work" holds what all editions share: description and subjects.
    String? description;
    var subjects = <String>[];
    if (workKey != null) {
      final work = await _getJson('$_baseUrl$workKey.json');
      if (work != null) {
        description = _description(work['description']);
        subjects = stringList(work['subjects']).take(6).toList();
        coverId ??= _firstCoverId(work['covers']);
      }
    }

    return OpenLibraryInfo(
      description: description,
      pageCount: _positive(pageCount),
      subjects: subjects,
      coverUrl: coverId == null
          ? null
          : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg',
      year: year,
    );
  }

  Future<Map<String, dynamic>?> _getJson(
    String url, [
    Map<String, dynamic>? queryParameters,
  ]) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        url,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException {
      return null;
    }
  }

  // Descriptions are either a string or {"type": ..., "value": "..."}.
  // Many end with a "----------" block of source links we don't want.
  static String? _description(Object? raw) {
    final text = raw is String
        ? raw
        : (raw is Map ? raw['value'] as String? : null);
    if (text == null) {
      return null;
    }
    final cleaned = text.split(RegExp(r'\n\s*-{5,}')).first.trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  // Open Library uses -1 for "no cover".
  static int? _firstCoverId(Object? covers) {
    if (covers is! List) {
      return null;
    }
    for (final id in covers) {
      if (id is num && id > 0) {
        return id.toInt();
      }
    }
    return null;
  }

  static int? _positive(int? value) =>
      (value == null || value <= 0) ? null : value;

  static String? _year(Object? date) {
    final match = RegExp(r'\d{4}').firstMatch(date is String ? date : '');
    return match?.group(0);
  }
}
