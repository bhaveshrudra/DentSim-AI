/// Public API endpoint configuration for the future shared backend client.
/// Never place an AI-provider secret or private credential in this value.
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  static Uri endpoint(String path) {
    if (!isConfigured) {
      throw StateError('API_BASE_URL has not been configured for this build.');
    }
    final normalizedBase = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse(normalizedBase).resolve(normalizedPath);
  }
}
