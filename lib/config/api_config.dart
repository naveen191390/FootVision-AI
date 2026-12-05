class ApiConfig {
  static const String baseUrl =
      'https://footvision-ai-backend.onrender.com';

  static const Duration requestTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 10);
  static const Duration analysisTimeout = Duration(minutes: 30);

  static Uri endpoint(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalizedPath');
  }
}
