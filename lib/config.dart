/// App-wide settings. Change these before building for the Play Store.
class AppConfig {
  /// Where the app looks up a company code (any Floware installation answers for its own code,
  /// and for the others listed in its App_Data\mobile-clients.json).
  static const String directoryUrl = 'https://flowareai.co.uk/FLOWARENEW/mobile/v1/directory';

  static const String appName = 'La Sovrana Orders';

  /// This app is only for La Sovrana: the company code is built in, so customers only type their
  /// user name and password. Set to '' to ask for a company code again (one app for several suppliers).
  static const String fixedCompanyCode = 'LA SOVRANA';
  static const String appVersion = '1.0.0';

  /// How long the app waits for the server.
  static const Duration timeout = Duration(seconds: 30);

  /// How many days of the customer's own app orders "Reorder" shows.
  static const int reorderDays = 14;
}
