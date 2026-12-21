import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_catalog_exception.dart';

void main() {
  group('BookCatalogException.canRetry', () {
    test('network, timeout and rate-limit failures can be retried', () {
      expect(const BookCatalogNetworkException().canRetry, isTrue);
      expect(const BookCatalogTimeoutException().canRetry, isTrue);
      expect(const BookCatalogRateLimitException().canRetry, isTrue);
    });

    test('only 5xx server failures can be retried', () {
      expect(const BookCatalogServerException(500).canRetry, isTrue);
      expect(const BookCatalogServerException(503).canRetry, isTrue);
      expect(const BookCatalogServerException(400).canRetry, isFalse);
      expect(const BookCatalogServerException(404).canRetry, isFalse);
    });

    test('an unreadable response is not retried automatically', () {
      expect(const BookCatalogMalformedResponseException().canRetry, isFalse);
    });
  });

  test('toString keeps the cause for logs', () {
    expect(
      const BookCatalogNetworkException(cause: 'boom').toString(),
      'BookCatalogNetworkException: boom',
    );
  });
}
