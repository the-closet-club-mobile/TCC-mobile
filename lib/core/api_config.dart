class ApiConfig {
  /// Django backend deployed on PWS.
  static const String pwsBaseUrl =
      'https://faiz-yusuf51-the-closet-club.pws.cs.ui.ac.id';

  /// Local Django when running the app in Chrome.
  static const String localBaseUrl = 'http://localhost:8000';

  /// Local Django when running the app on the Android emulator
  /// (10.0.2.2 is the emulator's alias for the host machine).
  static const String emulatorBaseUrl = 'http://10.0.2.2:8000';

  /// Active server. Defaults to PWS and can be overridden at run time:
  /// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: pwsBaseUrl,
  );
}
