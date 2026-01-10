import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for app settings with persistence
class SettingsProvider extends ChangeNotifier {
  static const String _keyAutoDeleteMedia = 'auto_delete_media';
  static const String _keyDefaultAudioDuration = 'default_audio_duration';
  static const String _keyDefaultScreenRecordDuration = 'default_screen_record_duration';

  SharedPreferences? _prefs;
  
  bool _autoDeleteMedia = true; // Default to true - delete on close
  int _defaultAudioDuration = 10;
  int _defaultScreenRecordDuration = 15;

  bool get autoDeleteMedia => _autoDeleteMedia;
  int get defaultAudioDuration => _defaultAudioDuration;
  int get defaultScreenRecordDuration => _defaultScreenRecordDuration;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _loadSettings();
  }

  void _loadSettings() {
    _autoDeleteMedia = _prefs?.getBool(_keyAutoDeleteMedia) ?? true;
    _defaultAudioDuration = _prefs?.getInt(_keyDefaultAudioDuration) ?? 10;
    _defaultScreenRecordDuration = _prefs?.getInt(_keyDefaultScreenRecordDuration) ?? 15;
    notifyListeners();
  }

  Future<void> setAutoDeleteMedia(bool value) async {
    _autoDeleteMedia = value;
    await _prefs?.setBool(_keyAutoDeleteMedia, value);
    notifyListeners();
  }

  Future<void> setDefaultAudioDuration(int duration) async {
    _defaultAudioDuration = duration.clamp(5, 60);
    await _prefs?.setInt(_keyDefaultAudioDuration, _defaultAudioDuration);
    notifyListeners();
  }

  Future<void> setDefaultScreenRecordDuration(int duration) async {
    _defaultScreenRecordDuration = duration.clamp(5, 60);
    await _prefs?.setInt(_keyDefaultScreenRecordDuration, _defaultScreenRecordDuration);
    notifyListeners();
  }
}
