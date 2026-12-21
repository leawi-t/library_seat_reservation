import '../../domain/book_item.dart';

/// Wire shapes of Open Library's `/search.json`. Nothing outside `data/` sees
/// these classes; the app only sees [BookItem].
class OpenLibrarySearchResponseDto {
  const OpenLibrarySearchResponseDto({
    required this.numFound,
    required this.docs,
  });

  /// Takes the decoded JSON as-is, so a wrong root type is a
  /// [FormatException] here and not a `TypeError` somewhere else.
  factory OpenLibrarySearchResponseDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object at the root.');
    }
    final rawDocs = json['docs'];
    if (rawDocs is! List<dynamic>) {
      throw const FormatException('Expected "docs" to be a list.');
    }
    return OpenLibrarySearchResponseDto(
      numFound: _asInt(json['numFound']) ?? 0,
      docs: [
        for (final item in rawDocs)
          if (item is Map<String, dynamic>) OpenLibraryBookDto.fromJson(item),
      ],
    );
  }

  final int numFound;
  final List<OpenLibraryBookDto> docs;
}

class OpenLibraryBookDto {
  const OpenLibraryBookDto({
    required this.title,
    required this.authorNames,
    required this.firstPublishYear,
    required this.isbns,
    required this.coverId,
    required this.subjects,
  });

  /// Every field is optional on the wire, so each one is read defensively.
  factory OpenLibraryBookDto.fromJson(Map<String, dynamic> json) {
    return OpenLibraryBookDto(
      title: _asString(json['title']),
      authorNames: _asStringList(json['author_name'], maxItems: 10),
      firstPublishYear: _asInt(json['first_publish_year']),
      // Not capped: the ISBN the student asked for may be anywhere in a long
      // list. Only the one chosen ISBN is stored in the BookItem.
      isbns: _asStringList(json['isbn']),
      coverId: _asInt(json['cover_i']),
      subjects: _asStringList(json['subject'], maxItems: 4),
    );
  }

  final String title;
  final List<String> authorNames;
  final int? firstPublishYear;
  final List<String> isbns;
  final int? coverId;
  final List<String> subjects;

  /// `null` when the record has no title or no valid ISBN. Such a record
  /// could not be reopened later (study notes and the detail route look books
  /// up by ISBN), so it is not shown at all. This is a product rule, see
  /// DECISIONS.md D1.
  ///
  /// Open Library knows nothing about our shelves, so availability stays
  /// `null` (unknown) instead of a made-up number.
  BookItem? toDomain({String? preferredIsbn}) {
    final isbn = _pickIsbn(preferredIsbn);
    if (title.isEmpty || isbn == null) return null;
    return BookItem(
      isbn: isbn,
      title: title,
      authors: authorNames,
      publishYear: firstPublishYear ?? 0,
      coverUrl: coverId == null
          ? ''
          : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg',
      subjectTags: subjects,
      availableReferenceCopies: null,
    );
  }

  String? _pickIsbn(String? preferredIsbn) {
    final valid = <String>[];
    for (final raw in isbns) {
      final normalized = BookItem.normalizeIsbn(raw);
      if (BookItem.isValidIsbn(normalized) && !valid.contains(normalized)) {
        valid.add(normalized);
      }
    }
    if (valid.isEmpty) return null;

    if (preferredIsbn != null) {
      final wanted = BookItem.normalizeIsbn(preferredIsbn);
      if (valid.contains(wanted)) return wanted;
    }
    for (final isbn in valid) {
      if (isbn.length == 13) return isbn;
    }
    return valid.first;
  }
}

String _asString(Object? value) => value is String ? value.trim() : '';

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

/// `["Silberschatz", null, 42, "  "]` -> `["Silberschatz"]`.
List<String> _asStringList(Object? value, {int? maxItems}) {
  if (value is! List<dynamic>) return const [];
  final result = <String>[];
  for (final item in value) {
    if (item is String && item.trim().isNotEmpty) {
      result.add(item.trim());
      if (maxItems != null && result.length >= maxItems) break;
    }
  }
  return result;
}
