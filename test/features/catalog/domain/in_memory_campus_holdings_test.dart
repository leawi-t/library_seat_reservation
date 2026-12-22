import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/catalog/data/in_memory_campus_holdings.dart';

void main() {
  final holdings = InMemoryCampusHoldings({'978-1-119-32091-3': 2});

  test('finds a book by its ISBN, ignoring hyphens', () {
    expect(holdings.copiesFor(['9781119320913']), 2);
  });

  test('finds a book by any one of its ISBNs', () {
    expect(holdings.copiesFor(['0470128720', '9781119320913']), 2);
  });

  test('is null, not zero, for a book the library does not list', () {
    expect(holdings.copiesFor(['9780133591620']), isNull);
    expect(holdings.copiesFor(const []), isNull);
  });
}
