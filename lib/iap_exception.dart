class IAPException implements Exception {
  final String message;

  const IAPException(this.message);

  @override
  String toString() => 'IAPException: $message';
}