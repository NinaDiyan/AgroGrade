/// Standardised application exception for consistent error handling.
///
/// All repository methods should catch Firebase exceptions and rethrow
/// them as [AppException] so that UI layers receive human-readable messages.
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const AppException(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  String toString() => 'AppException($code): $message';
}
