/// Which reference books the campus library holds, and how many copies.
///
/// Open Library describes books; it knows nothing about our shelves. This is
/// where that second piece of information comes from.
abstract interface class CampusHoldings {
  /// Copies of the book that any of [isbns] identifies, or `null` if the
  /// library does not list it (availability unknown, not zero).
  ///
  /// Takes every ISBN of the book because Open Library lists many editions
  /// under one record, and the library may have recorded any one of them.
  int? copiesFor(Iterable<String> isbns);
}
