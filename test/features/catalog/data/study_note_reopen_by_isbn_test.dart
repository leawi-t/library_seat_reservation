import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:library_seat_reservation/features/catalog/data/open_library_book_repository.dart';
import 'package:library_seat_reservation/features/catalog/data/shared_prefs_study_note_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/ai_study_summary.dart';
import 'package:library_seat_reservation/features/catalog/presentation/catalog_provider.dart';
import 'package:library_seat_reservation/features/catalog/presentation/study_notes_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/prefs_support.dart';

/// Why ISBN is the only book identifier: a note saved in one app run must be
/// able to reopen its book in the next one.
void main() {
  final summary = AiStudySummary(
    isbn: '9781119320913',
    bookTitle: 'Operating System Concepts',
    topic: 'Process scheduling',
    summary: 'Covers CPU scheduling.',
    keyConcepts: const ['Round Robin'],
    syllabusRelevance: 'Supports the scheduling module.',
    generatedAt: DateTime(2026, 12, 21, 10),
  );

  /// One "app run": saved notes in [prefs], books from Open Library via [client].
  ProviderContainer appRun(SharedPreferences prefs, MockClient client) {
    return ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        studyNoteRepositoryProvider.overrideWithValue(
          SharedPrefsStudyNoteRepository(prefs),
        ),
        bookRepositoryProvider.overrideWithValue(
          OpenLibraryBookRepository(
            client: client,
            userAgent: 'LibSpaceTest/1.0',
          ),
        ),
      ],
    );
  }

  test('a saved study note still opens its book after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final firstRun = appRun(
      prefs,
      MockClient((_) async => throw StateError('no request expected')),
    );
    await firstRun.read(studyNotesProvider.future);
    await firstRun.read(studyNotesProvider.notifier).saveSummary(summary);
    firstRun.dispose();

    final requests = <Uri>[];
    final secondRun = appRun(
      await simulateRestart(prefs),
      MockClient((request) async {
        requests.add(request.url);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'docs': [
                {
                  'title': 'Operating System Concepts',
                  'isbn': ['9781119320913'],
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(secondRun.dispose);

    final note = (await secondRun.read(studyNotesProvider.future)).single;
    final book = await secondRun.read(bookDetailProvider(note.isbn).future);

    expect(note.isbn, '9781119320913');
    expect(book?.title, 'Operating System Concepts');
    expect(requests.single.queryParameters['isbn'], '9781119320913');
  });
}
