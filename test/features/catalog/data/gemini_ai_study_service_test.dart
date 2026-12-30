import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/gemini_ai_study_service.dart';
import 'package:library_seat_reservation/features/catalog/domain/ai_study_exception.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_item.dart';

void main() {
  const book = BookItem(
    isbn: '9781119320913',
    title: 'Operating System Concepts',
    authors: ['Silberschatz'],
    publishYear: 2018,
    coverUrl: '',
    subjectTags: ['Processes'],
    availableReferenceCopies: 2,
  );

  String reply({bool refused = false, String summary = 'About scheduling.'}) {
    return jsonEncode({
      'refused': refused,
      'summary': summary,
      'keyConcepts': ['Round Robin', '  ', 5],
      'syllabusRelevance': 'Covers week 4.',
    });
  }

  GeminiAiStudyService serviceWith(
    AiTextGenerator generate, {
    Duration timeout = const Duration(seconds: 1),
  }) {
    return GeminiAiStudyService(
      generate: generate,
      timeout: timeout,
      clock: () => DateTime(2026, 12, 28),
    );
  }

  Future<void> expectFailure<T>(AiTextGenerator generate) {
    return expectLater(
      serviceWith(generate).generateSummary(book: book, topic: 'x'),
      throwsA(isA<T>()),
    );
  }

  test('maps a good reply and drops unusable concepts', () async {
    final summary = await serviceWith((_) async => reply())
        .generateSummary(book: book, topic: ' Scheduling ');

    expect(summary.topic, 'Scheduling');
    expect(summary.summary, 'About scheduling.');
    expect(summary.keyConcepts, ['Round Robin']);
    expect(summary.generatedAt, DateTime(2026, 12, 28));
  });

  test('sends only title, authors, subjects and topic', () async {
    late String sent;
    await serviceWith((prompt) async {
      sent = prompt;
      return reply();
    }).generateSummary(book: book, topic: 'Scheduling');

    final data = jsonDecode(sent) as Map<String, dynamic>;
    expect(data.keys, ['title', 'authors', 'subjects', 'topic']);
  });

  test('a refusal from the model is reported as blocked', () async {
    await expectFailure<AiSafetyBlockedException>(
      (_) async => reply(refused: true),
    );
  });

  test('a filter block passes through', () async {
    await expectFailure<AiSafetyBlockedException>(
      (_) async => throw const AiSafetyBlockedException(),
    );
  });

  test('wrong answers are reported as malformed', () async {
    for (final text in [null, 'not json', '[]', reply(summary: ' ')]) {
      await expectFailure<AiMalformedOutputException>((_) async => text);
    }
  });

  test('a reply that never comes times out', () async {
    await expectLater(
      serviceWith(
        (_) => Completer<String?>().future,
        timeout: const Duration(milliseconds: 10),
      ).generateSummary(book: book, topic: 'x'),
      throwsA(isA<AiTimeoutException>()),
    );
  });

  test('a transport failure is reported as a network error', () async {
    await expectFailure<AiNetworkException>(
      (_) async => throw Exception('offline'),
    );
  });

  test('truncates long topics by Unicode runes without splitting pairs', () {
    final longTopic = '${'a' * 199}📘extra';
    final data =
        jsonDecode(GeminiAiStudyService.buildPrompt(book, longTopic))
            as Map<String, dynamic>;
    final sentTopic = data['topic'] as String;
    expect(sentTopic.runes.length, 200);
    expect(sentTopic, '${'a' * 199}📘');
  });
}
