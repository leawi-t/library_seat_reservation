import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/study_note.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/failing_prefs.dart';
import '../../../support/prefs_support.dart';

void main() {
  StudyNote note({
    String id = 'note-1',
    String userId = 'user-1',
    DateTime? createdAt,
    String topic = 'Process scheduling',
  }) {
    return StudyNote(
      id: id,
      userId: userId,
      isbn: '9781119320913',
      bookTitle: 'Operating System Concepts',
      studyTopicQuery: topic,
      aiSummaryMarkdown: '## Summary\nCPU scheduling.',
      createdAt: createdAt ?? DateTime(2026, 12, 1, 10),
    );
  }

  late SharedPreferences prefs;
  late SharedPrefsStudyNoteRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repository = SharedPrefsStudyNoteRepository(prefs);
  });

  test('first launch: no notes, and no sample data is invented', () async {
    expect(await repository.getNotes('user-1'), isEmpty);
    expect(await repository.getNoteById('note-1'), isNull);
  });

  test('a saved note can be listed and fetched by id', () async {
    await repository.saveNote(note());

    expect(await repository.getNotes('user-1'), [note()]);
    expect(await repository.getNoteById('note-1'), note());
  });

  test('notes are listed newest first and only for the given user', () async {
    await repository.saveNote(
      note(id: 'old', createdAt: DateTime(2026, 11, 1)),
    );
    await repository.saveNote(
      note(id: 'new', createdAt: DateTime(2026, 12, 1)),
    );
    await repository.saveNote(note(id: 'other', userId: 'user-2'));

    final mine = await repository.getNotes('user-1');

    expect(mine.map((n) => n.id), ['new', 'old']);
  });

  test('saving a note with an existing id replaces it', () async {
    await repository.saveNote(note());
    await repository.saveNote(note(topic: 'Deadlocks'));

    final notes = await repository.getNotes('user-1');

    expect(notes, hasLength(1));
    expect(notes.single.studyTopicQuery, 'Deadlocks');
  });

  test('deleting removes only that note', () async {
    await repository.saveNote(note(id: 'a'));
    await repository.saveNote(note(id: 'b'));

    await repository.deleteNote('a');

    final notes = await repository.getNotes('user-1');
    expect(notes.map((n) => n.id), ['b']);
  });

  group('restart', () {
    test('saved notes are still there after the app restarts', () async {
      await repository.saveNote(note());

      final afterRestart = SharedPrefsStudyNoteRepository(
        await simulateRestart(prefs),
      );

      expect(await afterRestart.getNotes('user-1'), [note()]);
    });

    test('a deletion is still there after the app restarts', () async {
      await repository.saveNote(note());
      await repository.deleteNote('note-1');

      final afterRestart = SharedPrefsStudyNoteRepository(
        await simulateRestart(prefs),
      );

      expect(await afterRestart.getNotes('user-1'), isEmpty);
    });
  });

  group('bad storage', () {
    Future<SharedPrefsStudyNoteRepository> repositoryStoring(
      String value,
    ) async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsStudyNoteRepository.storageKey: value,
      });
      return SharedPrefsStudyNoteRepository(
        await SharedPreferences.getInstance(),
      );
    }

    test('text that is not JSON is reported', () async {
      final broken = await repositoryStoring('{broken');

      expect(() => broken.getNotes('user-1'), throwsA(isA<FormatException>()));
    });

    test('an unknown version is reported', () async {
      final broken = await repositoryStoring('{"version": 7, "notes": []}');

      expect(() => broken.getNotes('user-1'), throwsA(isA<FormatException>()));
    });

    test('a note with the wrong field types is reported', () async {
      final broken = await repositoryStoring(
        '{"version": 1, "notes": [{"id": 5}]}',
      );

      expect(() => broken.getNotes('user-1'), throwsA(isA<FormatException>()));
    });

    test('a failed write is reported to the caller', () async {
      final failing = SharedPrefsStudyNoteRepository(WriteFailingPreferences());

      expect(() => failing.saveNote(note()), throwsA(isA<StateError>()));
    });
  });
}
