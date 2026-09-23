class ApiKeys {
  ApiKeys._();

  static const String openRouterKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
  );

  static const String pixabayKey = String.fromEnvironment(
    'PIXABAY_API_KEY',
  );
}
