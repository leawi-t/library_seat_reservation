import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:library_seat_reservation/core/theme/app_theme.dart';
import 'package:library_seat_reservation/features/catalog/data/in_memory_book_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_catalog_exception.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_item.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_repository.dart';
import 'package:library_seat_reservation/features/catalog/presentation/book_catalog_screen.dart';
import 'package:library_seat_reservation/features/catalog/presentation/catalog_provider.dart';

class _ControlledBookRepository implements BookRepository {
  _ControlledBookRepository(this.completer);

  final Completer<List<BookItem>> completer;

  @override
  Future<List<BookItem>> searchBooks(String query) => completer.future;

  @override
  Future<BookItem?> getBookByIsbn(String isbn) async => null;
}

class _FakeBookRepository implements BookRepository {
  _FakeBookRepository({required this.onSearch});

  final Future<List<BookItem>> Function(String query) onSearch;

  @override
  Future<List<BookItem>> searchBooks(String query) => onSearch(query);

  @override
  Future<BookItem?> getBookByIsbn(String isbn) async => null;
}

Future<void> _pumpCatalog(
  WidgetTester tester, {
  required BookRepository repository,
  Size viewport = const Size(360, 800),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/catalog',
    routes: [
      GoRoute(
        path: '/catalog',
        builder: (context, state) => const BookCatalogScreen(),
        routes: [
          GoRoute(
            path: ':isbn',
            builder: (context, state) =>
                Scaffold(body: Text('opened ${state.pathParameters['isbn']}')),
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null, // no automatic retries in tests
      overrides: [bookRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
}

/// Types [text] and waits past the debounce, so the search actually runs.
Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows loading indicator while fetching books', (tester) async {
    final completer = Completer<List<BookItem>>();
    await _pumpCatalog(
      tester,
      repository: _ControlledBookRepository(completer),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('renders books, filters by query, handles empty, and navigates', (
    tester,
  ) async {
    await _pumpCatalog(tester, repository: InMemoryBookRepository());
    await tester.pumpAndSettle();

    expect(find.text('Operating System Concepts'), findsOneWidget);
    expect(find.text('2 ref. copies'), findsOneWidget);
    expect(find.text('No copies'), findsOneWidget);

    await _search(tester, 'Tanenbaum');

    expect(find.text('Modern Operating Systems'), findsOneWidget);
    expect(find.text('Operating System Concepts'), findsNothing);

    await _search(tester, 'nonexistent-topic-xyz');

    expect(
      find.text('No books match "nonexistent-topic-xyz".'),
      findsOneWidget,
    );
    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Operating System Concepts'));
    await tester.pumpAndSettle();

    expect(find.text('opened 9781119320913'), findsOneWidget);
  });

  group('errors', () {
    testWidgets('an unknown error shows the generic message and Retry', (
      tester,
    ) async {
      await _pumpCatalog(
        tester,
        repository: InMemoryBookRepository(shouldFail: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load book catalog.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('a network error says so, and Retry recovers', (tester) async {
      var attempts = 0;
      final repo = _FakeBookRepository(
        onSearch: (_) async {
          attempts++;
          if (attempts == 1) throw const BookCatalogNetworkException();
          return InMemoryBookRepository().searchBooks('');
        },
      );

      await _pumpCatalog(tester, repository: repo);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No connection to the book catalog. Check your internet and try again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.text('Operating System Concepts'), findsOneWidget);
    });

    testWidgets('an unreadable reply offers no Retry', (tester) async {
      final repo = _FakeBookRepository(
        onSearch: (_) async =>
            throw const BookCatalogMalformedResponseException(),
      );

      await _pumpCatalog(tester, repository: repo);
      await tester.pumpAndSettle();

      expect(
        find.text('The book catalog sent a reply we could not read.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('a rate limit tells the student how long to wait', (
      tester,
    ) async {
      final repo = _FakeBookRepository(
        onSearch: (_) async => throw const BookCatalogRateLimitException(
          retryAfter: Duration(seconds: 30),
        ),
      );

      await _pumpCatalog(tester, repository: repo);
      await tester.pumpAndSettle();

      expect(find.textContaining('Try again in 30 seconds.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  testWidgets('a failed pull-to-refresh keeps the list and says why', (
    tester,
  ) async {
    var attempts = 0;
    final repo = _FakeBookRepository(
      onSearch: (_) async {
        attempts++;
        if (attempts > 1) throw const BookCatalogNetworkException();
        return InMemoryBookRepository().searchBooks('');
      },
    );

    await _pumpCatalog(tester, repository: repo);
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('Operating System Concepts'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Operating System Concepts'), findsOneWidget);
    expect(
      find.text(
        'No connection to the book catalog. Check your internet and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Retry shows the spinner while it waits', (tester) async {
    var attempts = 0;
    final answer = Completer<List<BookItem>>();
    final repo = _FakeBookRepository(
      onSearch: (_) async {
        attempts++;
        if (attempts == 1) throw const BookCatalogNetworkException();
        return answer.future;
      },
    );

    await _pumpCatalog(tester, repository: repo);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    answer.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('No books found.'), findsOneWidget);
  });

  group('empty results', () {
    testWidgets('an empty catalog says so and offers Refresh', (tester) async {
      final repo = _FakeBookRepository(onSearch: (_) async => const []);

      await _pumpCatalog(tester, repository: repo);
      await tester.pumpAndSettle();

      expect(find.text('No books found.'), findsOneWidget);
      expect(find.text('Refresh'), findsOneWidget);
    });

    testWidgets('an empty search offers Clear search', (tester) async {
      final repo = _FakeBookRepository(onSearch: (_) async => const []);

      await _pumpCatalog(tester, repository: repo);
      await tester.pumpAndSettle();
      await _search(tester, 'xyz');

      expect(find.text('No books match "xyz".'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);
    });
  });

  testWidgets('searches after a pause in typing, not on every keystroke', (
    tester,
  ) async {
    final queries = <String>[];
    final repo = _FakeBookRepository(
      onSearch: (query) async {
        queries.add(query);
        return const [];
      },
    );

    await _pumpCatalog(tester, repository: repo);
    await tester.pumpAndSettle();
    expect(queries, ['']); // the first load

    await tester.enterText(find.byType(TextField), 'ope');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'operating');
    await tester.pump(
      const Duration(milliseconds: 300),
    ); // 300 ms since the last key
    expect(queries, ['']);

    await tester.pump(const Duration(milliseconds: 100)); // now past 350 ms
    await tester.pumpAndSettle();
    expect(queries, ['', 'operating']);
  });

  group('layout', () {
    testWidgets('fits 900 px wide without overflow', (tester) async {
      await _pumpCatalog(
        tester,
        repository: InMemoryBookRepository(),
        viewport: const Size(900, 800),
      );
      await tester.pumpAndSettle();

      expect(find.text('Operating System Concepts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
