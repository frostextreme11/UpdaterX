import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../config/supabase_config.dart';
import 'capture_service.dart';

/// Service for managing device registration and status updates
class DeviceRegistrationService {
  static final _supabase = Supabase.instance.client;
  static String? _deviceId;
  
  static String? get deviceId => _deviceId;

  /// Register this device with Supabase
  /// Call this from main app on startup
  static Future<String?> registerDevice() async {
    try {
      // Get device name
      final deviceName = await _getDeviceName();
      
      debugPrint('Registering device: $deviceName');
      
      // Check if device already registered
      final existingDevices = await _supabase
          .from('devices')
          .select('id')
          .eq('device_name', deviceName)
          .limit(1);

      if (existingDevices.isNotEmpty) {
        _deviceId = existingDevices[0]['id'] as String;
        debugPrint('Device already registered with ID: $_deviceId');
        
        // Update online status
        await updateDeviceStatus();
        return _deviceId;
      }

      // Register new device
      final response = await _supabase
          .from('devices')
          .insert({
            'device_name': deviceName,
            'battery_level': await CaptureService.getBatteryLevel(),
            'is_online': true,
            'last_seen': DateTime.now().toIso8601String(),
          })
          .select('id')
          .single();

      _deviceId = response['id'] as String;
      debugPrint('New device registered with ID: $_deviceId');
      return _deviceId;
    } catch (e) {
      debugPrint('Failed to register device: $e');
      return null;
    }
  }

  /// Get a unique device name
  static Future<String> _getDeviceName() async {
    try {
      // Use a combination of platform and a unique identifier
      if (Platform.isAndroid) {
        return 'Android_${DateTime.now().millisecondsSinceEpoch}';
      } else if (Platform.isIOS) {
        return 'iOS_${DateTime.now().millisecondsSinceEpoch}';
      }
    } catch (e) {
      debugPrint('Error getting device name: $e');
    }
    return 'Device_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Update device status (heartbeat)
  static Future<void> updateDeviceStatus() async {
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
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        ).timeout(const Duration(seconds: 10));
        latitude = position.latitude;
        longitude = position.longitude;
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

      await _supabase
          .from('devices')
          .update(updateData)
          .eq('id', _deviceId!);

      debugPrint('Device status updated');
    } catch (e) {
      debugPrint('Failed to update device status: $e');
    }
  }
}
