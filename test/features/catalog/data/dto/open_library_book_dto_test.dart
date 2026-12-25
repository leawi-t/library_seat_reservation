import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/dto/open_library_book_dto.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_item.dart';

void main() {
  group('OpenLibraryBookDto.toDomain', () {
    test('reads messy lists and prefers the 13-digit ISBN', () {
      final dto = OpenLibraryBookDto.fromJson({
        'title': '  Operating System Concepts  ',
        'author_name': ['Silberschatz', null, 123, '  Galvin  '],
        'first_publish_year': 2018,
        'isbn': ['0470128720', '978-1-119-32091-3'],
        'cover_i': 8231991,
        'subject': ['Operating systems', 'Processes'],
      });

      final book = dto.toDomain()!;

      expect(book.isbn, '9781119320913');
      expect(book.title, 'Operating System Concepts');
      expect(book.authors, ['Silberschatz', 'Galvin']);
      expect(book.publishYear, 2018);
      expect(
        book.coverUrl,
        'https://covers.openlibrary.org/b/id/8231991-M.jpg',
      );
    });

    test('availability is unknown, not invented', () {
      final book = OpenLibraryBookDto.fromJson({
        'title': 'A book',
        'isbn': ['9781119320913'],
      }).toDomain()!;

      expect(book.availableReferenceCopies, isNull);
      expect(book.edition, isEmpty);
    });

    test('skips an ISBN with a bad check digit and uses the valid one', () {
      final book = OpenLibraryBookDto.fromJson({
        'title': 'A book',
        'isbn': ['9781119320914', '9781119320913'],
      }).toDomain()!;

      expect(book.isbn, '9781119320913');
    });

    test('prefers the requested ISBN when the record carries it', () {
      final dto = OpenLibraryBookDto.fromJson({
        'title': 'A book',
        'isbn': ['0470128720', '9781119320913'],
      });

      expect(dto.toDomain(preferredIsbn: '0470128720')!.isbn, '0470128720');
      // Not on the record: do not stamp a foreign ISBN on it.
      expect(dto.toDomain(preferredIsbn: '1111111111')!.isbn, '9781119320913');
    });

    test('returns null for a record with no title or no valid ISBN', () {
      expect(
        OpenLibraryBookDto.fromJson({
          'title': '  ',
          'isbn': ['9781119320913'],
        }).toDomain(),
        isNull,
      );
      expect(
        OpenLibraryBookDto.fromJson({'title': 'No ISBN field'}).toDomain(),
        isNull,
      );
      expect(
        OpenLibraryBookDto.fromJson({
          'title': 'Junk ISBNs',
          'isbn': ['N/A', '123', 'OL82563W', '9781119320914'],
        }).toDomain(),
        isNull,
      );
    });

    test('numbers may arrive as strings, and missing fields are tolerated', () {
      final book = OpenLibraryBookDto.fromJson({
        'title': 'T',
        'isbn': ['9781119320913'],
        'first_publish_year': '1999',
        'cover_i': '77',
      }).toDomain()!;

      expect(book.publishYear, 1999);
      expect(book.coverUrl, endsWith('/77-M.jpg'));
      expect(book.authors, isEmpty);
    });

    test('keeps at most four subject tags and ten authors', () {
      final book = OpenLibraryBookDto.fromJson({
        'title': 'T',
        'isbn': ['9781119320913'],
        'subject': ['a', 'b', 'c', 'd', 'e', 'f'],
        'author_name': [for (var i = 0; i < 15; i++) 'Author $i'],
      }).toDomain()!;

      expect(book.subjectTags, ['a', 'b', 'c', 'd']);
      expect(book.authors, hasLength(10));
    });
  });

  group('OpenLibrarySearchResponseDto.fromJson', () {
    test('rejects a root that is not an object', () {
      expect(
        () => OpenLibrarySearchResponseDto.fromJson(<Object?>[]),
        throwsFormatException,
      );
    });

    test('rejects "docs" that is missing or not a list', () {
      expect(
        () => OpenLibrarySearchResponseDto.fromJson({'numFound': 1}),
        throwsFormatException,
      );
      expect(
        () => OpenLibrarySearchResponseDto.fromJson({'docs': 'nope'}),
        throwsFormatException,
      );
    });

    test('skips entries that are not objects', () {
      final dto = OpenLibrarySearchResponseDto.fromJson({
        'numFound': 2,
        'docs': [
          'junk',
          {
            'title': 'Real',
            'isbn': ['9781119320913'],
          },
        ],
      });

      expect(dto.docs, hasLength(1));
    });
  });

  // Hand-written JSON only proves we parse what we THINK the API sends. Save
  // one real response once (see EDITS.md). If this test finds no usable book,
  // the ISBN rules are too strict for Open Library's real data: tell the team.
  test('parses a real saved Open Library response', () {
    final json = jsonDecode(
      File('test/fixtures/open_library_search.json').readAsStringSync(),
    );

    final dto = OpenLibrarySearchResponseDto.fromJson(json);
    final books = dto.docs.map((d) => d.toDomain()).whereType<BookItem>();

    expect(dto.docs, isNotEmpty);
    expect(books, isNotEmpty);
  });
}
