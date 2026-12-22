import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/book_catalog_exception.dart';
import '../domain/book_item.dart';
import '../domain/book_repository.dart';
import '../domain/campus_holdings.dart';
import 'dto/open_library_book_dto.dart';

/// [BookRepository] backed by the Open Library REST API.
///
/// Does not own [client]: the provider that created it closes it, so this
/// class must never call `client.close()`. It imports no `dart:io`, but only
/// Android is a supported target; browser behaviour (CORS, the User-Agent
/// header) is untested.
class OpenLibraryBookRepository implements BookRepository {
  OpenLibraryBookRepository({
    required this._client,
    required this._userAgent,
    Uri? baseUri,
    this.timeout = const Duration(seconds: 10),
    this.limit = 20,
    this.defaultQuery = 'operating systems',
    this.holdings,
  }) : _baseUri = baseUri ?? Uri.https('openlibrary.org');

  final http.Client _client;
  final String _userAgent;
  final Uri _baseUri;

  /// `package:http` has no timeout of its own. `Future.timeout` stops waiting
  /// but does not cancel the request itself.
  final Duration timeout;

  /// Results per search.
  final int limit;

  /// Searched when the student has typed nothing.
  final String defaultQuery;

  static const String _searchFields =
      'title,author_name,first_publish_year,isbn,cover_i,subject';

  final CampusHoldings? holdings;

  @override
  Future<List<BookItem>> searchBooks(String query) {
    final trimmed = query.trim();
    final effective = trimmed.isEmpty ? defaultQuery : trimmed;

    return _guard(() async {
      final json = await _getJson(
        _searchUri({'q': effective, 'limit': '$limit'}),
      );
      final response = OpenLibrarySearchResponseDto.fromJson(json);

      // Records with a title but no valid ISBN are skipped on purpose and are
      // not an error. If no record even has a title, the shape is wrong.
      if (response.docs.isNotEmpty &&
          response.docs.every((doc) => doc.title.isEmpty)) {
        throw const FormatException('No record has a title.');
      }

      final books = <BookItem>[];
      for (final doc in response.docs) {
        final book = doc.toDomain(
          availableCopies: holdings?.copiesFor(doc.normalizedIsbns),
        );
        if (book != null) books.add(book);
      }
      return List<BookItem>.unmodifiable(books);
    });
  }

  @override
  Future<BookItem?> getBookByIsbn(String isbn) {
    final normalized = BookItem.normalizeIsbn(isbn);
    if (!BookItem.isValidIsbn(normalized)) return Future.value();

    return _guard(() async {
      try {
        final json = await _getJson(_searchUri(_isbnLookup(normalized)));
        final response = OpenLibrarySearchResponseDto.fromJson(json);
        final matchingDoc = response.docs
            .where((doc) => doc.normalizedIsbns.contains(normalized))
            .firstOrNull;

        if (matchingDoc == null) return null;

        return matchingDoc.toDomain(
          preferredIsbn: normalized,
          availableCopies: holdings?.copiesFor(matchingDoc.normalizedIsbns),
        );
      } on BookCatalogServerException catch (e) {
        if (e.statusCode == 404) return null; // "no such book" is not a failure
        rethrow;
      }
    });
  }

  static Map<String, String> _isbnLookup(String isbn) => {
    'isbn': isbn,
    'limit': '1',
  };

  Uri _searchUri(Map<String, String> params) => _baseUri.replace(
    path: '/search.json',
    queryParameters: {...params, 'fields': _searchFields},
  );

  Future<Object?> _getJson(Uri uri) async {
    final response = await _client
        .get(
          uri,
          headers: {'Accept': 'application/json', 'User-Agent': _userAgent},
        )
        .timeout(timeout);

    if (response.statusCode == 429) {
      throw BookCatalogRateLimitException(
        retryAfter: _parseRetryAfter(response.headers['retry-after']),
      );
    }
    if (response.statusCode != 200) {
      throw BookCatalogServerException(response.statusCode);
    }
    // Decode the bytes as UTF-8 ourselves so names such as "Gagné" do not
    // depend on the response's charset header.
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Integer seconds only. The HTTP-date form is not supported: it would need
  /// `http_parser` (platform-independent) as a direct dependency, plus tests.
  /// The UI then says "wait a moment".
  static Duration? _parseRetryAfter(String? raw) {
    final seconds = int.tryParse(raw?.trim() ?? '');
    if (seconds == null) return null;
    return Duration(seconds: seconds < 0 ? 0 : seconds);
  }

  /// Translates every low-level failure into a [BookCatalogException].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action(); // must be awaited, or async errors skip the catch
    } on BookCatalogException {
      rethrow;
    } on TimeoutException catch (e) {
      throw BookCatalogTimeoutException(cause: e);
    } on http.ClientException catch (e) {
      throw BookCatalogNetworkException(cause: e);
    } on FormatException catch (e) {
      throw BookCatalogMalformedResponseException(cause: e);
    } on Exception catch (e) {
      // Fallback for transport exceptions that package:http does not turn into
      // a ClientException, for example TLS failures. It would also catch an unexpected
      // Exception from future repository code: add explicit handling for new
      // exception types ABOVE this branch. `Error`s (bugs) are not caught.
      // `cause` keeps the real type for the logs.
      throw BookCatalogNetworkException(cause: e);
    }
  }
}
