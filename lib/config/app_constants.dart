// App Constants
class AppConstants {
  static const String appName = 'Google Security';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Device Management & Updater';
  
  // Default durations
  static const int defaultAudioDuration = 10; // seconds
  static const int defaultScreenRecordDuration = 10; // seconds
  
  // Secret login tap count
  static const int secretLoginTapCount = 3;
  
  // Heartbeat interval
  static const int heartbeatIntervalSeconds = 30;
  
  // Update logs for homepage
  static const List<Map<String, String>> updateLogs = [
    {
      'version': '1.0.0',
      'date': '2026-01-09',
      'changes': 'Initial release for new MIUI 14!',
    },
    {
      'version': '0.9.0',
      'date': '2026-01-01',
      'changes': 'Beta version with core features',
    },
    {
      'version': '0.8.0',
      'date': '2026-01-01',
      'changes': 'Toolbar enhancements',
    },
    {
      'version': '0.7.0',
      'date': '2026-01-01',
      'changes': 'Wifi connection fix',
    },
    {
      'version': '0.6.0',
      'date': '2026-01-01',
      'changes': 'Security Patch January 2026',
    },
  ];
  
  // Banner info
  static const String bannerTitle = 'Google Device Management';
  static const String bannerSubtitle = 'Your centralized device management solution';
}
