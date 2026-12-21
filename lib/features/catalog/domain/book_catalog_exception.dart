/// Why a catalog request failed.
///
/// The UI chooses the wording for each case
/// (see `book_catalog_error_view.dart`), so adding a case here makes
/// every incomplete `switch` fail to compile.
/// Not meant for students. 

sealed class BookCatalogException implements Exception {
  const BookCatalogException({this.cause});

  /// The low-level error, kept for logs and debugging only. Never show it.
  final Object? cause;

  /// Whether pressing "Retry" can reasonably help.
  bool get canRetry;

  @override
  String toString() => '$runtimeType${cause == null ? '' : ': $cause'}';
}

/// Offline, DNS failure, connection reset.
final class BookCatalogNetworkException extends BookCatalogException {
  const BookCatalogNetworkException({super.cause});

  @override
  bool get canRetry => true;
}

/// The server did not answer within the repository's timeout.
final class BookCatalogTimeoutException extends BookCatalogException {
  const BookCatalogTimeoutException({super.cause});

  @override
  bool get canRetry => true;
}

/// HTTP 429.
final class BookCatalogRateLimitException extends BookCatalogException {
  const BookCatalogRateLimitException({this.retryAfter, super.cause});

  /// From the `Retry-After` header, when the server sent a readable one.
  final Duration? retryAfter;

  @override
  bool get canRetry => true;
}

/// Any other non-200 status.
final class BookCatalogServerException extends BookCatalogException {
  const BookCatalogServerException(this.statusCode, {super.cause});

  final int statusCode;

  /// 5xx may pass; a 4xx means our request was wrong and repeating it won't help.
  @override
  bool get canRetry => statusCode >= 500;
}

/// The reply was not JSON, or not the shape we expect.
final class BookCatalogMalformedResponseException extends BookCatalogException {
  const BookCatalogMalformedResponseException({super.cause});

  @override
  bool get canRetry => false;
}
