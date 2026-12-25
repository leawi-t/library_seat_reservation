import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/dto/open_library_book_dto.dart';

OpenLibraryBookDto dtoWithSubjects(List<Object?> subjects) {
  return OpenLibraryBookDto.fromJson({
    'title': 'Operating System Concepts',
    'isbn': ['9781119320913'],
    'subject': subjects,
  });
}

void main() {
  group('subject tags', () {
    test('drops other-language headings and keeps the English ones', () {
      final book = dtoWithSubjects([
        'Operating systems (Computers)',
        'Entwurf',
        'Systeme exploitation',
        'Betriebssystem',
        'Computer science',
      ]).toDomain()!;

      expect(book.subjectTags, [
        'Operating systems (Computers)',
        'Computer science',
      ]);
    });

    test('drops headings with accents or non-Latin letters', () {
      final book = dtoWithSubjects([
        "Systèmes d'exploitation (Informatique)",
        'Betriebssysteme für Rechner',
        'Операционные системы',
        'ስርዓተ ክዋኔ',
        'Algorithms',
      ]).toDomain()!;

      expect(book.subjectTags, ['Algorithms']);
    });

    test('chooses the four tags after filtering, not before', () {
      // The first four are all foreign: a cap applied first would leave none.
      final book = dtoWithSubjects([
        'Entwurf',
        'Betriebssystem',
        'Systeme exploitation',
        'Sistemas operativos',
        'Operating systems (Computers)',
        'Computer science',
        'Algorithms',
        'Concurrency',
        'Memory management',
      ]).toDomain()!;

      expect(book.subjectTags, [
        'Operating systems (Computers)',
        'Computer science',
        'Algorithms',
        'Concurrency',
      ]);
    });

    test('removes duplicates that differ only in capital letters', () {
      final book = dtoWithSubjects([
        'Operating systems (Computers)',
        'operating systems (computers)',
      ]).toDomain()!;

      expect(book.subjectTags, ['Operating systems (Computers)']);
    });

    test('no English heading at all gives no tags, not foreign ones', () {
      final book = dtoWithSubjects(['Entwurf', 'Betriebssystem']).toDomain()!;

      expect(book.subjectTags, isEmpty);
    });
  });

  group('campus copies', () {
    test('are unknown unless the library lists the book', () {
      final book = dtoWithSubjects(const []).toDomain()!;

      expect(book.availableReferenceCopies, isNull);
    });

    test('are copied onto the book when given', () {
      final book = dtoWithSubjects(const []).toDomain(availableCopies: 2)!;

      expect(book.availabilityLabel, '2 ref. copies');
    });
  });
}
