import '../domain/book_item.dart';
import '../domain/campus_holdings.dart';

/// SIMULATED holdings: the library has no API (see DECISIONS.md D2).
class InMemoryCampusHoldings implements CampusHoldings {
  InMemoryCampusHoldings(Map<String, int> copiesByIsbn)
      : _copies = {
          for (final entry in copiesByIsbn.entries)
            BookItem.normalizeIsbn(entry.key): entry.value,
        };

  final Map<String, int> _copies;

  @override
  int? copiesFor(Iterable<String> isbns) {
    for (final isbn in isbns) {
      final copies = _copies[BookItem.normalizeIsbn(isbn)];
      if (copies != null) return copies;
    }
    return null;
  }
}
