// Generated with Claude, reviewed and modified by <your name>.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/domain/ai_study_service.dart';
import 'package:library_seat_reservation/features/catalog/domain/ai_study_summary.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_item.dart';
import 'package:library_seat_reservation/features/catalog/presentation/ai_study_provider.dart';

/// Each request waits until the test answers it.
class _ControlledService implements AiStudyService {
  final replies = <Completer<AiStudySummary>>[];

  @override
  bool get sendsDataOffDevice => false;

  @override
  Future<AiStudySummary> generateSummary({
    required BookItem book,
    required String topic,
  }) {
    final reply = Completer<AiStudySummary>();
    replies.add(reply);
    return reply.future;
  }
}

void main() {
  const book = BookItem(
    isbn: '9781119320913',
    title: 'Operating System Concepts',
    authors: [],
    publishYear: 2018,
    coverUrl: '',
    subjectTags: [],
    availableReferenceCopies: null,
  );

  AiStudySummary summaryFor(String topic) => AiStudySummary(
    isbn: book.isbn,
    bookTitle: book.title,
    topic: topic,
    summary: 's',
    keyConcepts: const ['c'],
    syllabusRelevance: 'r',
    generatedAt: DateTime(2026, 12, 28),
  );

  late _ControlledService service;
  late ProviderContainer container;

  setUp(() {
    service = _ControlledService();
    container = ProviderContainer(
      overrides: [aiStudyServiceProvider.overrideWithValue(service)],
    );
  });
  tearDown(() => container.dispose());

  test('an older reply cannot overwrite a newer one', () async {
    final notifier = container.read(aiStudySummaryProvider.notifier);
    final first = notifier.generate(book: book, topic: 'first');
    final second = notifier.generate(book: book, topic: 'second');

    service.replies[1].complete(summaryFor('second'));
    await second;
    service.replies[0].complete(summaryFor('first'));
    await first;

    expect(container.read(aiStudySummaryProvider).value?.topic, 'second');
  });

  test('a discarded request stays discarded', () async {
    final notifier = container.read(aiStudySummaryProvider.notifier);
    final request = notifier.generate(book: book, topic: 'first');

    notifier.discard();
    service.replies[0].complete(summaryFor('first'));
    await request;

    expect(container.read(aiStudySummaryProvider).value, isNull);
  });
}
