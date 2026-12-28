class GoogleDesktopOAuth {
  static const String clientId = String.fromEnvironment(
    'DEGLITCH_GOOGLE_DESKTOP_CLIENT_ID',
  );

  static const String clientSecret = String.fromEnvironment(
    'DEGLITCH_GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  static const bool isConfigured = clientId != '' && clientSecret != '';
}
