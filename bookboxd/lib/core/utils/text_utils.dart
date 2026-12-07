// Small helpers for reading API JSON and formatting text.

/// Casts a JSON object to a map, or gives an empty map for anything else.
Map<String, dynamic> asStringMap(Object? value) =>
    value is Map ? value.cast<String, dynamic>() : const <String, dynamic>{};

/// Keeps only the strings of a JSON list.
List<String> stringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const <String>[];

/// Google Books categories look like "Fiction / Science Fiction / General".
/// This splits them into "Fiction", "Science Fiction" without duplicates.
List<String> splitCategories(Object? value) {
  final result = <String>[];
  for (final category in stringList(value)) {
    for (final part in category.split('/')) {
      final name = part.trim();
      if (name.isEmpty || name == 'General' || result.contains(name)) {
        continue;
      }
      result.add(name);
    }
  }
  return result;
}

/// Google Books sends cover links as http://, which Android blocks by
/// default, and adds a page-curl effect we don't want.
String? secureImageUrl(Object? url) {
  if (url is! String || url.isEmpty) {
    return null;
  }
  return url
      .replaceFirst('http://', 'https://')
      .replaceAll('&edge=curl', '');
}

/// Turns the simple HTML in Google Books descriptions into plain text.
String htmlToPlainText(String html) {
  var text = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>\s*', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'<[^>]+>'), '');

  // &amp; goes last, so "&amp;lt;" becomes "&lt;" and not "<".
  const entities = {
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
    '&amp;': '&',
  };
  for (final entry in entities.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  text = text.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (match) => String.fromCharCode(int.parse(match.group(1)!)),
  );

  return text
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// "just now", "5m", "3h", "2d" or a date like "2026-11-04".
String formatRelativeDate(DateTime date, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(date);
  if (difference.inMinutes < 1) {
    return 'just now';
  }
  if (difference.inHours < 1) {
    return '${difference.inMinutes}m';
  }
  if (difference.inDays < 1) {
    return '${difference.inHours}h';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays}d';
  }
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// "1 rating", "12 ratings".
String pluralize(int count, String singular, [String? plural]) =>
    '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';
