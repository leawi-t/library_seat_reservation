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
      // Capped only to bound memory. The four tags we keep are chosen in
      // toDomain, AFTER removing other-language headings. Capping at four
      // here would keep the first four of whatever language they are in.
      subjects: _asStringList(json['subject'], maxItems: 60),
    );
  }

  final String title;
  final List<String> authorNames;
  final int? firstPublishYear;
  final List<String> isbns;
  final int? coverId;
  final List<String> subjects;

  /// Every ISBN of this record, normalised, valid, without duplicates.
  List<String> get normalizedIsbns {
    final valid = <String>[];
    for (final raw in isbns) {
      final normalized = BookItem.normalizeIsbn(raw);
      if (BookItem.isValidIsbn(normalized) && !valid.contains(normalized)) {
        valid.add(normalized);
      }
    }
    return valid;
  }

  /// `null` when the record has no title or no valid ISBN. Such a record
  /// could not be reopened later (study notes and the detail route look books
  /// up by ISBN), so it is not shown at all. See DECISIONS.md D1.
  ///
  /// [availableCopies] comes from the campus holdings list, if the library
  /// lists this book. Open Library itself knows nothing about our shelves, so
  /// without it availability stays `null` (unknown).
  BookItem? toDomain({String? preferredIsbn, int? availableCopies}) {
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
      subjectTags: _englishSubjects(subjects).take(4).toList(),
      availableReferenceCopies: availableCopies,
    );
  }

  String? _pickIsbn(String? preferredIsbn) {
    final valid = normalizedIsbns;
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

/// Open Library merges the subject headings of every language edition of a
/// work into one list ("Operating systems (Computers)", "Entwurf",
/// "Systeme exploitation", "Betriebssystem", ...) and no field says which
/// heading is in which language. So this is a HEURISTIC, not language
/// detection: a heading is dropped if it contains a non-ASCII character
/// (accents, Cyrillic, Amharic, CJK) or a word from the list below.
///
/// Known limits: a foreign heading in plain ASCII whose words are not listed
/// gets through, and an English heading containing a listed word is dropped.
/// Extend the list from what you see in test/fixtures/open_library_search.json.
const Set<String> _nonEnglishSubjectWords = {
  // German
  'entwurf', 'betriebssystem', 'betriebssysteme', 'systeme',
  'programmierung', 'und', 'der', 'die', 'das',
  // French
  'exploitation', 'systemes', 'et', 'les', 'des', 'du',
  // Spanish, Portuguese, Italian
  'sistemas', 'sistema', 'operativos', 'operativo', 'operativi', 'sistemi',
  'programacion', 'los', 'las', 'del', 'para',
};

final RegExp _asciiOnly = RegExp(r'^[\x00-\x7F]+$');
final RegExp _notLetters = RegExp(r'[^a-z]+');

List<String> _englishSubjects(List<String> subjects) {
  final seen = <String>{};
  final result = <String>[];
  for (final subject in subjects) {
    if (!_asciiOnly.hasMatch(subject)) continue;
    final words = subject.toLowerCase().split(_notLetters);
    if (words.any(_nonEnglishSubjectWords.contains)) continue;
    if (seen.add(subject.toLowerCase())) result.add(subject);
  }
  return result;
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
