import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to handle all permission requests
class PermissionService {
  static const String _keyPermissionsRequested = 'permissions_requested';

  /// Check if this is first launch (permissions not yet requested)
  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_keyPermissionsRequested) ?? false);
  }

  /// Mark permissions as requested
  static Future<void> markPermissionsRequested() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPermissionsRequested, true);
  }

  /// Request all required permissions
  static Future<void> requestAllPermissions() async {
    debugPrint('PermissionService: Requesting all permissions...');
    
    // Request camera
    final camera = await Permission.camera.request();
    debugPrint('Camera permission: $camera');
    
    // Request microphone
    final microphone = await Permission.microphone.request();
    debugPrint('Microphone permission: $microphone');
    
    // Request location
    final location = await Permission.location.request();
    debugPrint('Location permission: $location');
    
    // Request background location if foreground granted
    if (location.isGranted) {
      final bgLocation = await Permission.locationAlways.request();
      debugPrint('Background location permission: $bgLocation');
    }
    
    // Request storage
    final storage = await Permission.storage.request();
    debugPrint('Storage permission: $storage');
    
    // Request notifications
    final notification = await Permission.notification.request();
    debugPrint('Notification permission: $notification');

    // Mark as requested
    await markPermissionsRequested();
    debugPrint('PermissionService: All permissions requested');
  }

  /// Check if all critical permissions are granted
  static Future<bool> hasAllCriticalPermissions() async {
    final camera = await Permission.camera.isGranted;
    final microphone = await Permission.microphone.isGranted;
    final location = await Permission.location.isGranted;
    
    return camera && microphone && location;
  }
}
