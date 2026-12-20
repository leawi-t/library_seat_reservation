import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/domain/book_catalog_exception.dart';

void main() {
  test('Only 5xx server failures can be retried', () {
    expect(BookCatalogServerException(statusCode: 503).canRetry, isTrue);
    expect(BookCatalogServerException(statusCode: 404).canRetry, isFalse);
  });
}
