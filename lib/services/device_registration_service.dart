import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../config/supabase_config.dart';
import 'capture_service.dart';

/// Service for managing device registration and status updates
class DeviceRegistrationService {
  static final _supabase = Supabase.instance.client;
  static String? _deviceId;
  static String? _uniqueDeviceKey;
  
  static const String _deviceKeyPref = 'updaterx_device_key';
  static const String _deviceIdPref = 'updaterx_device_id';
  
  static String? get deviceId => _deviceId;

  /// Register this device with Supabase
  /// Uses persistent device key stored in SharedPreferences
  static Future<String?> registerDevice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Get or create unique device key (persists across app restarts)
      _uniqueDeviceKey = prefs.getString(_deviceKeyPref);
      if (_uniqueDeviceKey == null) {
        _uniqueDeviceKey = const Uuid().v4();
        await prefs.setString(_deviceKeyPref, _uniqueDeviceKey!);
        debugPrint('Created new device key: $_uniqueDeviceKey');
      } else {
        debugPrint('Using existing device key: $_uniqueDeviceKey');
      }
      
      // Get device brand/model for display name
      final deviceDisplayName = await _getDeviceDisplayName();
      debugPrint('Device display name: $deviceDisplayName');
      
      // Check if device already registered using unique key
      final existingDevices = await _supabase
          .from('devices')
          .select('id, custom_name')
          .eq('device_name', _uniqueDeviceKey!)
          .limit(1);

      if (existingDevices.isNotEmpty) {
        _deviceId = existingDevices[0]['id'] as String;
        await prefs.setString(_deviceIdPref, _deviceId!);
        debugPrint('Device already registered with ID: $_deviceId');
        
        // Only update status, NOT the custom_name if it's already set
        final existingCustomName = existingDevices[0]['custom_name'] as String?;
        if (existingCustomName == null || existingCustomName.isEmpty) {
          // Set initial custom_name to device display name
          await updateDeviceStatus(customName: deviceDisplayName);
        } else {
          // Don't overwrite existing custom_name
          await updateDeviceStatus();
        }
        return _deviceId;
      }

      // Get initial location
      double? latitude;
      double? longitude;
      try {
        final position = await _getCurrentPosition();
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
        }
      } catch (e) {
        debugPrint('Could not get initial location: $e');
      }

      // Get battery level
      int batteryLevel = 50;
      try {
        batteryLevel = await CaptureService.getBatteryLevel();
      } catch (e) {
        debugPrint('Could not get battery: $e');
      }

      // Register new device (use unique key as device_name, brand/model as custom_name)
      final response = await _supabase
          .from('devices')
          .insert({
            'device_name': _uniqueDeviceKey,
            'custom_name': deviceDisplayName, // Use actual device name initially
            'battery_level': batteryLevel,
            'is_online': true,
            'last_seen': DateTime.now().toIso8601String(),
            'latitude': latitude,
            'longitude': longitude,
          })
          .select('id')
          .single();

      _deviceId = response['id'] as String;
      await prefs.setString(_deviceIdPref, _deviceId!);
      debugPrint('New device registered with ID: $_deviceId');
      return _deviceId;
    } catch (e) {
      debugPrint('Failed to register device: $e');
      return null;
    }
  }

  /// Get device display name (brand + model)
  static Future<String> _getDeviceDisplayName() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        final brand = androidInfo.brand;
        final model = androidInfo.model;
        // Format: "Samsung Galaxy S21" or "Xiaomi Redmi Note 10"
        return '${_capitalize(brand)} $model';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.name;
      }
    } catch (e) {
      debugPrint('Error getting device name: $e');
    }
    return 'Unknown Device';
  }
  
  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  /// Get current position with proper error handling
  /// Get current position with proper error handling and fallback
  static Future<Position?> _getCurrentPosition() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location services are disabled');
        return null;
      }

      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('Location permission denied');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permission permanently denied');
        return null;
      }

      // 1. Try to get last known position as fallback
      Position? position = await Geolocator.getLastKnownPosition();

      // 2. Try to get fresh position
      try {
        final freshPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 15),
        );
        // If we got a fresh position, use it
        position = freshPosition;
        debugPrint('Got fresh location: ${position.latitude}, ${position.longitude}');
      } catch (e) {
        debugPrint('Error getting fresh location: $e');
        if (position != null) {
          debugPrint('Falling back to last known location: ${position.latitude}, ${position.longitude}');
        }
      }
      
      return position;
    } catch (e) {
      debugPrint('Error getting location: $e');
      return null;
    }
  }

  /// Update device status (heartbeat) - does NOT change custom_name unless specified
  static Future<void> updateDeviceStatus({String? customName}) async {
    if (_deviceId == null) return;

    try {
      // Get battery level
      int batteryLevel = 50;
      try {
        batteryLevel = await CaptureService.getBatteryLevel();
      } catch (e) {
        debugPrint('Could not get battery: $e');
      }

      // Get location
      double? latitude;
      double? longitude;
      try {
        final position = await _getCurrentPosition();
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
        }
      } catch (e) {
        debugPrint('Could not get location: $e');
      }

      final updateData = <String, dynamic>{
        'last_seen': DateTime.now().toIso8601String(),
        'is_online': true,
        'battery_level': batteryLevel,
      };

      if (latitude != null && longitude != null) {
        updateData['latitude'] = latitude;
        updateData['longitude'] = longitude;
      }
      
      // Only update custom_name if explicitly provided (first registration)
      if (customName != null) {
        updateData['custom_name'] = customName;
      }

      await _supabase
          .from('devices')
          .update(updateData)
          .eq('id', _deviceId!);

      debugPrint('Device status updated: battery=$batteryLevel, lat=$latitude, lng=$longitude');
    } catch (e) {
      debugPrint('Failed to update device status: $e');
    }
  }
}
