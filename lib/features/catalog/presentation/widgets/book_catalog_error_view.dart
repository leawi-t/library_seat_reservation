import 'package:flutter/material.dart';

import '../../../../core/widgets/status_message_view.dart';
import '../../domain/book_catalog_exception.dart';

/// What a student sees when the catalog cannot be loaded.
///
/// The inner `switch` has no default branch on purpose: adding a case to
/// [BookCatalogException] stops the app compiling until it is handled here.
class BookCatalogErrorView extends StatelessWidget {
  const BookCatalogErrorView({
    required this.error,
    required this.onRetry,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final copy = _copyForError(error);

    return StatusMessageView(
      icon: copy.icon,
      message: copy.message,
      actionLabel: copy.canRetry ? 'Retry' : null,
      onAction: copy.canRetry ? onRetry : null,
    );
  }
}

class _ErrorCopy {
  const _ErrorCopy({
    required this.icon,
    required this.message,
    required this.canRetry,
  });

  final IconData icon;
  final String message;
  final bool canRetry;
}

/// The same wording as [BookCatalogErrorView], for places that only need text.
String bookCatalogErrorMessage(Object error) => _copyForError(error).message;

_ErrorCopy _copyForError(Object error) => switch (error) {
      final BookCatalogException e => _copyFor(e),
      _ => const _ErrorCopy(
          icon: Icons.error_outline,
          message: 'Could not load book catalog.',
          canRetry: true,
        ),
    };

_ErrorCopy _copyFor(BookCatalogException e) {
  return switch (e) {
    BookCatalogNetworkException() => _ErrorCopy(
        icon: Icons.wifi_off_outlined,
        message:
            'No connection to the book catalog. Check your internet and try again.',
        canRetry: e.canRetry,
      ),
    BookCatalogTimeoutException() => _ErrorCopy(
        icon: Icons.schedule_outlined,
        message: 'The book catalog took too long to answer. Please try again.',
        canRetry: e.canRetry,
      ),
    BookCatalogRateLimitException(:final retryAfter) => _ErrorCopy(
        icon: Icons.hourglass_top_outlined,
        message: retryAfter == null
            ? 'Too many searches in a short time. Wait a moment and try again.'
            : 'Too many searches in a short time. Try again in '
                '${retryAfter.inSeconds < 1 ? 1 : retryAfter.inSeconds} seconds.',
        canRetry: e.canRetry,
      ),
    BookCatalogServerException() => _ErrorCopy(
        icon: Icons.cloud_off_outlined,
        message: e.canRetry
            ? 'The book catalog is having problems right now. Please try again later.'
            : 'The book catalog could not handle that search.',
        canRetry: e.canRetry,
      ),
    BookCatalogMalformedResponseException() => _ErrorCopy(
        icon: Icons.warning_amber_rounded,
        message: 'The book catalog sent a reply we could not read.',
        canRetry: e.canRetry,
      ),
  };
}
