import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/in_memory_book_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_catalog_exception.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_item.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_repository.dart';
import 'package:library_seat_reservation/features/catalog/presentation/catalog_provider.dart';

/// Every search waits until the test answers it, so the test chooses the order.
class _RecordingRepository implements BookRepository {
  final calls = <({String query, Completer<List<BookItem>> answer})>[];

  @override
  Future<List<BookItem>> searchBooks(String query) {
    final answer = Completer<List<BookItem>>();
    calls.add((query: query, answer: answer));
    return answer.future;
  }

  @override
  Future<BookItem?> getBookByIsbn(String isbn) async => null;
}

class _FailingRepository implements BookRepository {
  int searches = 0;

  @override
  Future<List<BookItem>> searchBooks(String query) async {
    searches++;
    throw const BookCatalogRateLimitException();
  }

  @override
  Future<BookItem?> getBookByIsbn(String isbn) async => null;
}

ProviderContainer _container(BookRepository repository) {
  final container = ProviderContainer(
    retry: (retryCount, error) => null,
    overrides: [bookRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  container.listen(bookCatalogProvider, (_, _) {}); // keep it alive
  return container;
}

void main() {
  late List<BookItem> books;

  setUp(() async {
    books = await InMemoryBookRepository().searchBooks('');
  });

  // Both tests below are about the generation counter in BookCatalogNotifier.
  // To check they are real: delete `generation != _generation` from refresh()
  // and both must fail.
  group('a stale refresh cannot overwrite a newer result', () {
    test('when the student searched for something else meanwhile', () async {
      final repo = _RecordingRepository();
      final container = _container(repo);
      repo.calls[0].answer.complete([books.first]);
      await container.read(bookCatalogProvider.future);

      final refreshing = container.read(bookCatalogProvider.notifier).refresh();
      container.read(bookSearchQueryProvider.notifier).setQuery('dart');
      await pumpEventQueue(); // let the rebuild for the new query start
      expect(repo.calls.map((c) => c.query), ['', '', 'dart']);

      repo.calls[2].answer.complete([books.last]); // the new search wins
      await container.read(bookCatalogProvider.future);
      repo.calls[1].answer.complete([books.first]); // the old refresh ends last
      await refreshing;

      expect(container.read(bookCatalogProvider).value, [books.last]);
    });

    test('when two refreshes with the same query overlap', () async {
      final repo = _RecordingRepository();
      final container = _container(repo);
      repo.calls[0].answer.complete([books.first]);
      await container.read(bookCatalogProvider.future);

      final notifier = container.read(bookCatalogProvider.notifier);
      final refreshA = notifier.refresh();
      final refreshB = notifier.refresh(); // same query, started later
      expect(repo.calls, hasLength(3));

      repo.calls[2].answer.complete([books.last]); // B answers first
      await refreshB;
      repo.calls[1].answer.complete([books.first]); // A answers last
      await refreshA;

      expect(container.read(bookCatalogProvider).value, [books.last]);
    });
  });

  // Controlled time: testWidgets uses a fake clock, so pump() can jump past
  // any retry delay without really waiting.
  testWidgets(
    'a failed search is not retried automatically, and Retry searches again',
    (tester) async {
      final repo = _FailingRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [bookRepositoryProvider.overrideWithValue(repo)],
          child: Consumer(
            builder: (context, ref, _) {
              ref.watch(bookCatalogProvider);
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump(); // the first search fails
      await tester.pump(const Duration(seconds: 30)); // far past any backoff

      final container = ProviderScope.containerOf(
        tester.element(find.byType(Consumer)),
      );
      expect(repo.searches, 1);
      expect(container.read(bookCatalogProvider).hasError, isTrue);

      container.invalidate(bookCatalogProvider); // what the Retry button does
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));

      expect(repo.searches, 2);
    },
  );
}
