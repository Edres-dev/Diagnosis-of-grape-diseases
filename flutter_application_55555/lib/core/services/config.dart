class Config {
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5067',
  );

  static String apiBaseUrl = defaultApiBaseUrl;
}
