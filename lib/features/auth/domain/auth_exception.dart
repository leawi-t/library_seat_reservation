sealed class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InvalidCredentialsException extends AuthException {
  const InvalidCredentialsException([
    super.message = 'Invalid email or password.',
  ]);
}

class EmailAlreadyInUseException extends AuthException {
  const EmailAlreadyInUseException([
    super.message = 'An account already exists for that email.',
  ]);
}

class WeakPasswordException extends AuthException {
  const WeakPasswordException([
    super.message = 'Password must be at least 6 characters.',
  ]);
}

class AuthNetworkException extends AuthException {
  const AuthNetworkException([
    super.message = 'Network error. Check your connection and try again.',
  ]);
}

class AuthUnknownException extends AuthException {
  const AuthUnknownException([
    super.message = 'Authentication failed. Please try again.',
  ]);
}
