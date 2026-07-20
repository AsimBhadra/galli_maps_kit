class GalliException implements Exception {
  final String message;
  const GalliException(this.message);

  @override
  String toString() => 'GalliException: $message';
}
