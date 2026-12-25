import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_message_view.dart';
import '../domain/book_item.dart';
import 'catalog_provider.dart';
import 'widgets/availability_badge.dart';
import 'widgets/book_catalog_error_view.dart';
import 'widgets/book_cover_placeholder.dart';

class BookCatalogScreen extends ConsumerStatefulWidget {
  const BookCatalogScreen({super.key});

  @override
  ConsumerState<BookCatalogScreen> createState() => _BookCatalogScreenState();
}

class _BookCatalogScreenState extends ConsumerState<BookCatalogScreen> {
  static const Duration _searchPause = Duration(milliseconds: 350);

  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(bookSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Searches after a pause in typing, not on every keystroke: each search is
  /// an HTTP request now.
  void _onSearchChanged(String value) {
    // The clear button follows the text box, which changes immediately.
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchPause, () {
      if (!mounted) return;
      ref.read(bookSearchQueryProvider.notifier).setQuery(value);
    });
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    ref.read(bookSearchQueryProvider.notifier).setQuery(value);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(bookSearchQueryProvider.notifier).clear();
    setState(() {});
  }

  Future<void> _refresh() async {
    final error = await ref.read(bookCatalogProvider.notifier).refresh();
    if (error == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(bookCatalogErrorMessage(error))));
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(bookSearchQueryProvider);
    final booksAsync = ref.watch(bookCatalogProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Book catalog')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.spacingMd,
                  AppTheme.spacingSm,
                  AppTheme.spacingMd,
                  AppTheme.spacingSm,
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onSubmitted: _onSearchSubmitted,
                  decoration: InputDecoration(
                    hintText: 'Search books, authors, or ISBN',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: _clearSearch,
                          ),
                    filled: true,
                    fillColor: colors.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: booksAsync.when(
                  // Retry and Refresh show the spinner while they wait.
                  skipLoadingOnRefresh: false,
                  loading: () => const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: AppTheme.spacingSm),
                        Text('Loading books...'),
                      ],
                    ),
                  ),
                  error: (error, stackTrace) => BookCatalogErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(bookCatalogProvider),
                  ),
                  data: (books) => _buildBooks(books, query),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBooks(List<BookItem> books, String query) {
    final trimmed = query.trim();

    return RefreshIndicator(
      onRefresh: _refresh,
      child: books.isEmpty
          // Scrollable even when empty, so pull-to-refresh still works.
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 64),
                StatusMessageView(
                  icon: Icons.menu_book_outlined,
                  message: trimmed.isEmpty
                      ? 'No books found.'
                      : 'No books match "$trimmed".',
                  actionLabel: trimmed.isEmpty ? 'Refresh' : 'Clear search',
                  onAction: trimmed.isEmpty
                      ? () => ref.invalidate(bookCatalogProvider)
                      : _clearSearch,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              itemCount: books.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppTheme.spacingSm + 4),
              itemBuilder: (context, index) => _BookListCard(
                book: books[index],
                onTap: () =>
                    context.go(AppRoutes.bookDetail(books[index].isbn)),
              ),
            ),
    );
  }
}

class _BookListCard extends StatelessWidget {
  const _BookListCard({required this.book, required this.onTap});

  final BookItem book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingSm + 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCoverPlaceholder(title: book.title, coverUrl: book.coverUrl),
              const SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Text(
                      book.authorsLabel,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.publicationLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    AvailabilityBadge(book: book),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
