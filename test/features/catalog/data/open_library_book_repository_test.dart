import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:library_seat_reservation/features/catalog/data/open_library_book_repository.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_catalog_exception.dart';

/// Bytes and explicit charset, so non-Latin-1 text in a test body survives.
http.Response jsonResponse(
  Object body, {
  int status = 200,
  Map<String, String> headers = const {},
}) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8', ...headers},
  );
}

Map<String, Object> doc({
  String title = 'Operating System Concepts',
  List<Object?> authors = const ['Silberschatz'],
  List<String> isbns = const ['9781119320913'],
}) {
  return {
    'title': title,
    'author_name': authors,
    'isbn': isbns,
    'first_publish_year': 2018,
  };
}

OpenLibraryBookRepository repoFor(
  MockClient client, {
  Duration timeout = const Duration(seconds: 1),
}) {
  return OpenLibraryBookRepository(
    client: client,
    userAgent: 'LibSpaceTest/1.0',
    timeout: timeout,
  );
}

void main() {
  group('searchBooks', () {
    test('sends the query, a limit, a field list and a User-Agent', () async {
      late http.Request seen;
      final repo = repoFor(
        MockClient((request) async {
          seen = request;
          return jsonResponse({
            'numFound': 1,
            'docs': [doc()],
          });
        }),
      );

      final books = await repo.searchBooks('  tanenbaum ');

      expect(books.single.title, 'Operating System Concepts');
      expect(seen.url.host, 'openlibrary.org');
      expect(seen.url.path, '/search.json');
      expect(seen.url.queryParameters['q'], 'tanenbaum');
      expect(seen.url.queryParameters['limit'], '20');
      expect(seen.url.queryParameters['fields'], contains('title'));
      expect(seen.headers['User-Agent'], contains('LibSpaceTest'));
    });

    test('an empty query searches the default query', () async {
      late http.Request seen;
      final repo = repoFor(
        MockClient((request) async {
          seen = request;
          return jsonResponse({'docs': <Object>[]});
        }),
      );

      await repo.searchBooks('   ');

      expect(seen.url.queryParameters['q'], 'operating systems');
    });

    test('no results is an empty list, not an error', () async {
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({'numFound': 0, 'docs': <Object>[]}),
        ),
      );

      expect(await repo.searchBooks('zzzz'), isEmpty);
    });

    test('non-ASCII text survives decoding', () async {
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({
            'docs': [
              doc(authors: ['Gagné', 'ኢትዮጵያ']),
            ],
          }),
        ),
      );

      final books = await repo.searchBooks('x');

      expect(books.single.authors, ['Gagné', 'ኢትዮጵያ']);
    });

    test('a record with a bad title is skipped, the rest are kept', () async {
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({
            'docs': [doc(title: ''), doc(title: 'Good one')],
          }),
        ),
      );

      expect((await repo.searchBooks('x')).map((b) => b.title), ['Good one']);
    });

    test(
      'a record with a title but no valid ISBN is skipped, not an error',
      () async {
        final repo = repoFor(
          MockClient(
            (_) async => jsonResponse({
              'docs': [
                doc(isbns: const []),
                doc(title: 'Bad check digit', isbns: const ['9781119320914']),
                doc(title: 'Has ISBN'),
              ],
            }),
          ),
        );

        expect((await repo.searchBooks('x')).map((b) => b.title), ['Has ISBN']);
      },
    );

    test(
      'titled records that all lack a valid ISBN give an empty list',
      () async {
        final repo = repoFor(
          MockClient(
            (_) async => jsonResponse({
              'docs': [doc(isbns: const [])],
            }),
          ),
        );

        expect(await repo.searchBooks('x'), isEmpty);
      },
    );

    test('a response where no record has a title is malformed', () async {
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({
            'docs': [doc(title: ''), doc(title: ' ')],
          }),
        ),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogMalformedResponseException>()),
      );
    });
  });

  group('searchBooks failures', () {
    test(
      '429 becomes a rate-limit error with Retry-After in seconds',
      () async {
        final repo = repoFor(
          MockClient(
            (_) async =>
                jsonResponse({}, status: 429, headers: {'retry-after': '5'}),
          ),
        );

        await expectLater(
          repo.searchBooks('x'),
          throwsA(
            isA<BookCatalogRateLimitException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 5),
            ),
          ),
        );
      },
    );

    test(
      '429 with an HTTP-date Retry-After reports rate limiting, no delay',
      () async {
        final repo = repoFor(
          MockClient(
            (_) async => jsonResponse(
              {},
              status: 429,
              headers: {'retry-after': 'Fri, 01 Jan 2100 00:00:00 GMT'},
            ),
          ),
        );

        await expectLater(
          repo.searchBooks('x'),
          throwsA(
            isA<BookCatalogRateLimitException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              isNull,
            ),
          ),
        );
      },
    );

    test(
      '429 with an unreadable Retry-After still reports rate limiting',
      () async {
        final repo = repoFor(
          MockClient(
            (_) async =>
                jsonResponse({}, status: 429, headers: {'retry-after': 'soon'}),
          ),
        );

        await expectLater(
          repo.searchBooks('x'),
          throwsA(
            isA<BookCatalogRateLimitException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              isNull,
            ),
          ),
        );
      },
    );

    test('500 is a retryable server error, 400 is not', () async {
      final failing500 = repoFor(
        MockClient((_) async => jsonResponse({}, status: 500)),
      );
      final failing400 = repoFor(
        MockClient((_) async => jsonResponse({}, status: 400)),
      );

      await expectLater(
        failing500.searchBooks('x'),
        throwsA(
          isA<BookCatalogServerException>().having(
            (e) => e.canRetry,
            'canRetry',
            isTrue,
          ),
        ),
      );
      await expectLater(
        failing400.searchBooks('x'),
        throwsA(
          isA<BookCatalogServerException>().having(
            (e) => e.canRetry,
            'canRetry',
            isFalse,
          ),
        ),
      );
    });

    test('a request that never answers times out', () async {
      final repo = repoFor(
        MockClient((_) => Completer<http.Response>().future),
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogTimeoutException>()),
      );
    });

    test('a client exception becomes a network error', () async {
      final repo = repoFor(
        MockClient((_) async => throw http.ClientException('connection reset')),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogNetworkException>()),
      );
    });

    test('a socket-level failure becomes a network error', () async {
      final repo = repoFor(
        MockClient((_) async => throw const SocketException('down')),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogNetworkException>()),
      );
    });

    test('a TLS failure becomes a network error', () async {
      final repo = repoFor(
        MockClient((_) async => throw HandshakeException('bad certificate')),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogNetworkException>()),
      );
    });

    test('text that is not JSON is malformed', () async {
      final repo = repoFor(
        MockClient((_) async => http.Response('{bad json', 200)),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogMalformedResponseException>()),
      );
    });

    test('a JSON list at the root is malformed', () async {
      final repo = repoFor(MockClient((_) async => jsonResponse(<Object>[])));

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogMalformedResponseException>()),
      );
    });

    test('"docs" that is not a list is malformed', () async {
      final repo = repoFor(
        MockClient((_) async => jsonResponse({'docs': 'nope'})),
      );

      await expectLater(
        repo.searchBooks('x'),
        throwsA(isA<BookCatalogMalformedResponseException>()),
      );
    });
  });

  group('getBookByIsbn', () {
    test('normalises hyphens and asks for that ISBN', () async {
      late http.Request seen;
      final repo = repoFor(
        MockClient((request) async {
          seen = request;
          return jsonResponse({
            'docs': [doc()],
          });
        }),
      );

      final book = await repo.getBookByIsbn('978-1-119-32091-3');

      expect(book?.isbn, '9781119320913');
      expect(seen.url.queryParameters['isbn'], '9781119320913');
      expect(seen.url.queryParameters['limit'], '1');
    });

    test('a fresh repository instance can look up an ISBN', () async {
      // A unit test of the lookup only. The restart scenario (note saved,
      // app restarted, book reopened) is study_note_reopen_by_isbn_test.dart.
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({
            'docs': [doc()],
          }),
        ),
      );

      expect(
        (await repo.getBookByIsbn('9781119320913'))?.title,
        'Operating System Concepts',
      );
    });

    test('no match is null, not an error', () async {
      final repo = repoFor(
        MockClient((_) async => jsonResponse({'docs': <Object>[]})),
      );

      expect(await repo.getBookByIsbn('9781119320913'), isNull);
    });
    test('does not return a book with a different ISBN', () async {
      final repo = repoFor(
        MockClient(
          (_) async => jsonResponse({
            'docs': [
              doc(title: 'Different Book', isbns: ['9780306406157']),
            ],
          }),
        ),
      );

      final book = await repo.getBookByIsbn('9781119320913');

      expect(book, isNull);
    });
    test('404 is null, but 500 is an error', () async {
      final notFound = repoFor(
        MockClient((_) async => jsonResponse({}, status: 404)),
      );
      final broken = repoFor(
        MockClient((_) async => jsonResponse({}, status: 500)),
      );

      expect(await notFound.getBookByIsbn('9781119320913'), isNull);
      await expectLater(
        broken.getBookByIsbn('9781119320913'),
        throwsA(isA<BookCatalogServerException>()),
      );
    });

    test(
      'input that is not a valid ISBN is null without calling the server',
      () async {
        var requests = 0;
        final repo = repoFor(
          MockClient((_) async {
            requests++;
            return jsonResponse({'docs': <Object>[]});
          }),
        );

        expect(await repo.getBookByIsbn('OL999W'), isNull); // a work key
        expect(
          await repo.getBookByIsbn('9781119320914'),
          isNull,
        ); // bad check digit
        expect(await repo.getBookByIsbn('  - '), isNull); // blank
        expect(requests, 0);
      },
    );
  });
}
