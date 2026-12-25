import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/in_memory_book_repository.dart';
import '../domain/book_item.dart';
import '../domain/book_repository.dart';

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  return InMemoryBookRepository();
});

final bookSearchQueryProvider =
    NotifierProvider<BookSearchQueryNotifier, String>(
      BookSearchQueryNotifier.new,
    );

class BookSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

/// Riverpod 3 retries a failed provider on its own (up to 10 times, with
/// growing delays). Here the student decides: there is a Retry button, and
/// retrying a 429 automatically would hit a service that just asked us to
/// slow down.
Duration? _noAutomaticRetry(int retryCount, Object error) => null;

final bookCatalogProvider =
    AsyncNotifierProvider<BookCatalogNotifier, List<BookItem>>(
      BookCatalogNotifier.new,
      retry: _noAutomaticRetry,
    );

class BookCatalogNotifier extends AsyncNotifier<List<BookItem>> {
  /// Numbers the operations that may write [state]. A rebuild (new query,
  /// Retry button) and every [refresh] take a new number; a finished refresh
  /// only writes if its number is still the latest.
  int _generation = 0;

  @override
  Future<List<BookItem>> build() {
    _generation++;
    final repository = ref.watch(bookRepositoryProvider);
    final query = ref.watch(bookSearchQueryProvider);
    return repository.searchBooks(query);
  }

  /// Pull-to-refresh. The old list stays on screen until a new one arrives,
  /// and also when the request fails.
  ///
  /// Returns the error if the request failed, so the screen can report it,
  /// and null otherwise (including when a newer operation superseded it).
  Future<Object?> refresh() async {
    final generation = ++_generation;
    final query = ref.read(bookSearchQueryProvider);
    final result = await AsyncValue.guard(
      () => ref.read(bookRepositoryProvider).searchBooks(query),
    );
    // Gone, or superseded by a newer refresh or a rebuild.
    if (!ref.mounted || generation != _generation) return null;
    if (result.hasError) return result.error;
    state = result;
    return null;
  }
}

// Not autoDispose: AiStudySummaryScreen reads its `.future`, and a BookItem is
// small.
final bookDetailProvider = FutureProvider.family<BookItem?, String>(
  (ref, isbn) => ref.watch(bookRepositoryProvider).getBookByIsbn(isbn),
  retry: _noAutomaticRetry,
);
