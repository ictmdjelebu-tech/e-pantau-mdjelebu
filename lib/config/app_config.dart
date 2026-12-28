// App Configuration - System-wide settings for e-PANTAU MDJ

class AppConfig {
  // App Info
  static const String appName = 'e-PANTAU MDJ';
  static const String appTitle = 'Sistem Pemantauan Tugasan dan Rondaan Berjadual';
  static const String tagline = 'Pantau • Lapor • Tindakan';
  static const String organisation = 'Majlis Daerah Jelebu';
  static const String appVersion = '3.3.0'; // keep in sync with pubspec.yaml version
  static const String appBuild = '4';

  // Google Apps Script web app URL (ends with /exec).
  // Set at build time:  flutter run --dart-define=EPANTAU_API_URL=https://script.google.com/macros/s/XXXX/exec
  // or paste it into defaultApiUrl below.
  static const String defaultApiUrl = '';
  static const String apiUrl = String.fromEnvironment('EPANTAU_API_URL', defaultValue: defaultApiUrl);

  // Feature Flags
  static const bool requireMockCheck = true; // Reject mocked GPS

  // Time Windows
  static const int editWindowHours = 15; // Records editable for 15 hours
  static const int checkInRadiusMeters = 500;

  // Attendance Settings
  static const String workStartTime = '08:00';
  static const String workEndTime = '17:00';

  // Photo evidence (keeps uploads small for Apps Script)
  static const double photoMaxWidth = 1280;
  static const int photoQuality = 60;
  static const int maxPhotosPerReport = 5;

  // How often open screens refresh from the Sheet (no real-time push)
  static const Duration notificationPollInterval = Duration(minutes: 1);
  static const Duration dashboardRefreshInterval = Duration(minutes: 5);
}
