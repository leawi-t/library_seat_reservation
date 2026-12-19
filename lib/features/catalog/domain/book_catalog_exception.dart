sealed class BookCatalogException implements Exception {
  const BookCatalogException(this.message);

  final String message;

  bool get canRetry;

  @override
  String toString() => message;
}

final class BookCatalogNetworkException extends BookCatalogException {
  const BookCatalogNetworkException({
    String message = 'Could not reach the book catalog server. Check your connection and try again.'
  }) : super(message);

  @override
  bool get canRetry => true;
}

final class BookCatalogTimeoutException extends BookCatalogException {
  const BookCatalogTimeoutException({
    String message = 'The book catalog server took too long to respond. Please retry..',
  }) : super(message);

  @override
  bool get canRetry => true;
}

final class BookCatalogRateLimitException extends BookCatalogException {
  const BookCatalogRateLimitException({
    this.retryAfter, 
    String message = 'Too many requests. Wait a moment and retry.'
  }) : super(message);

  final Duration? retryAfter;

  @override
  bool get canRetry => true;
}

final class BookCatalogServerException extends BookCatalogException {
  const BookCatalogServerException({
    required this.statusCode,
    String message = 'An unexpected error occurred while processing your request.',
  }) : super(message);

  final int statusCode;

  @override
  bool get canRetry => true;
}

final class BookCatalogMalformedResponseException extends BookCatalogException {
  const BookCatalogMalformedResponseException({
    String message = 'Could not reach the AI study helper. Check your connection and try again.',
  }) : super(message);

  @override
  bool get canRetry => false;
}
