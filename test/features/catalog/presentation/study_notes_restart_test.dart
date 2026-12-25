import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/ai_study_summary.dart';
import 'package:library_seat_reservation/features/catalog/presentation/study_notes_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/prefs_support.dart';

void main() {
  final summary = AiStudySummary(
    isbn: '9781119320913',
    bookTitle: 'Operating System Concepts',
    topic: 'Process scheduling',
    summary: 'Covers CPU scheduling algorithms.',
    keyConcepts: const ['Round Robin', 'Time quantum'],
    syllabusRelevance: 'Supports the CPU scheduling module.',
    generatedAt: DateTime(2026, 12, 16, 10),
  );

  /// One "app run" over [prefs].
  ProviderContainer appRun(SharedPreferences prefs) {
    return ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        studyNoteRepositoryProvider.overrideWithValue(
          SharedPrefsStudyNoteRepository(prefs),
        ),
      ],
    );
  }

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('a saved AI study note is still listed after a restart', () async {
    final firstRun = appRun(prefs);
    expect(await firstRun.read(studyNotesProvider.future), isEmpty);
    await firstRun.read(studyNotesProvider.notifier).saveSummary(summary);
    firstRun.dispose();

    final secondRun = appRun(await simulateRestart(prefs));
    addTearDown(secondRun.dispose);
    final notes = await secondRun.read(studyNotesProvider.future);

    expect(notes.single.bookTitle, 'Operating System Concepts');
    expect(notes.single.studyTopicQuery, 'Process scheduling');
    expect(notes.single.aiSummaryMarkdown, summary.toMarkdown());
  });

  test('a deleted note stays deleted after a restart', () async {
    final firstRun = appRun(prefs);
    final saved = await firstRun
        .read(studyNotesProvider.notifier)
        .saveSummary(summary);
    await firstRun.read(studyNotesProvider.notifier).deleteNote(saved.id);
    firstRun.dispose();

    final secondRun = appRun(await simulateRestart(prefs));
    addTearDown(secondRun.dispose);

    expect(await secondRun.read(studyNotesProvider.future), isEmpty);
  });
}
