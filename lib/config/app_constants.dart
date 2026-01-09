// App Constants
class AppConstants {
  static const String appName = 'Xiaomi Device Management';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Device Management & Monitoring';
  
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
      'changes': 'Initial release for security updates!',
    },
    {
      'version': '0.9.0',
      'date': '2026-01-01',
      'changes': 'Beta version with core features',
    },
  ];
  
  // Banner info
  static const String bannerTitle = 'Xiaomi Device Management';
  static const String bannerSubtitle = 'Your centralized device management solution';
}
