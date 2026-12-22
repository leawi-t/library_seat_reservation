import 'package:freezed_annotation/freezed_annotation.dart';

part 'book_item.freezed.dart';
part 'book_item.g.dart';

@freezed
abstract class BookItem with _$BookItem {
  const BookItem._();

  const factory BookItem({
    required String isbn,
    required String title,
    required List<String> authors,
    required int publishYear,
    @Default('') String edition,
    required String coverUrl,
    required List<String> subjectTags,
    // null = the source cannot say (Open Library knows nothing about our
    // shelves). 0 = we know there are no copies.
    required int? availableReferenceCopies,
  }) = _BookItem;

  factory BookItem.fromJson(Map<String, dynamic> json) =>
      _$BookItemFromJson(json);

  bool get hasKnownAvailability => availableReferenceCopies != null;

  /// False for "zero copies" AND for "unknown". Check [hasKnownAvailability]
  /// first wherever the difference matters (for example before disabling a
  /// borrow button).
  bool get hasAvailableCopies => (availableReferenceCopies ?? 0) > 0;

  String get authorsLabel =>
      authors.isEmpty ? 'Unknown author' : authors.join(', ');

  String get publicationLabel =>
      edition.trim().isEmpty ? '$publishYear' : '$edition · $publishYear';

  String get availabilityLabel {
    final copies = availableReferenceCopies;
    if (copies == null) return 'Availability unknown';
    if (copies <= 0) return 'No copies';
    if (copies == 1) return '1 ref. copy';
    return '$copies ref. copies';
  }

  /// Normalizes an ISBN by stripping hyphens and spaces and uppercasing `X`.
  static String normalizeIsbn(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '').trim().toUpperCase();

  /// True for an ISBN-10, or an ISBN-13 starting 978/979, whose check digit
  /// is correct (hyphens and spaces are ignored).
  ///
  /// An ISBN is the key study notes are saved under, so the shape alone is
  /// not enough.
  static bool isValidIsbn(String raw) {
    final isbn = normalizeIsbn(raw);

    if (RegExp(r'^(?:978|979)\d{10}$').hasMatch(isbn)) {
      var sum = 0;
      for (var i = 0; i < 13; i++) {
        sum += int.parse(isbn[i]) * (i.isEven ? 1 : 3);
      }
      return sum % 10 == 0;
    }

    if (RegExp(r'^\d{9}[\dX]$').hasMatch(isbn)) {
      var sum = 0;
      for (var i = 0; i < 10; i++) {
        final digit = isbn[i] == 'X' ? 10 : int.parse(isbn[i]);
        sum += digit * (10 - i);
      }
      return sum % 11 == 0;
    }

    return false;
  }

  /// Returns true when this book matches [rawQuery] across title, authors,
  /// subject tags, or normalized ISBN.
  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;

    if (title.toLowerCase().contains(query)) return true;
    if (authors.any((author) => author.toLowerCase().contains(query))) {
      return true;
    }
    if (subjectTags.any((tag) => tag.toLowerCase().contains(query))) {
      return true;
    }

    final normalizedQuery = normalizeIsbn(rawQuery);
    if (normalizedQuery.isNotEmpty &&
        normalizeIsbn(isbn).contains(normalizedQuery)) {
      return true;
    }

    return false;
  }
}
