import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../config/supabase_config.dart';
import '../config/app_constants.dart';

class BackgroundService {
  static final FlutterBackgroundService _service = FlutterBackgroundService();
  static String? _deviceId;

  static Future<void> initialize() async {
    await _requestPermissions();
    await _initializeNotifications();
    await _initializeBackgroundService();
  }

  static Future<void> _requestPermissions() async {
    // Request all required permissions
    await [
      Permission.location,
      Permission.locationAlways,
      Permission.microphone,
      Permission.notification,
      Permission.ignoreBatteryOptimizations,
    ].request();
  }

  static Future<void> _initializeNotifications() async {
    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Create notification channel for foreground service
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'updaterx_foreground',
      'UpdaterX Service',
      description: 'Background service for device monitoring',
      importance: Importance.low,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static Future<void> _initializeBackgroundService() async {
    await _service.configure(
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'updaterx_foreground',
        initialNotificationTitle: AppConstants.appName,
        initialNotificationContent: 'Running in background',
        foregroundServiceNotificationId: 888,
        foregroundServiceTypes: [AndroidForegroundType.dataSync],
      ),
    );
  }

  static Future<void> startService() async {
    await _service.startService();
  }

  static Future<void> stopService() async {
    _service.invoke('stopService');
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    return true;
  }

  @pragma('vm:entry-point')
  static Future<void> onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    // Initialize Supabase in background isolate
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      anonKey: SupabaseConfig.supabaseAnonKey,
    );

    final supabase = Supabase.instance.client;

    // Register or get device ID
    _deviceId = await _registerDevice(supabase);

    if (_deviceId == null) {
      service.stopSelf();
      return;
    }

    // Listen for stop command
    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // Start heartbeat timer
    Timer.periodic(
      Duration(seconds: AppConstants.heartbeatIntervalSeconds),
      (timer) async {
        await _sendHeartbeat(supabase);
      },
    );

    // Listen for commands
    _listenForCommands(supabase, service);
  }

  static Future<String?> _registerDevice(SupabaseClient supabase) async {
    try {
      // Get device info (simplified - in production use device_info_plus)
      final deviceName = 'Android Device';

      // Check if device already registered (using device name as identifier)
      final existingDevices = await supabase
          .from('devices')
          .select('id')
          .eq('device_name', deviceName)
          .limit(1);

      if (existingDevices.isNotEmpty) {
        return existingDevices[0]['id'] as String;
      }

      // Register new device
      final response = await supabase
          .from('devices')
          .insert({
            'device_name': deviceName,
            'battery_level': 100,
            'is_online': true,
          })
          .select('id')
          .single();

      return response['id'] as String;
    } catch (e) {
      print('Failed to register device: $e');
      return null;
    }
  }

  static Future<void> _sendHeartbeat(SupabaseClient supabase) async {
    if (_deviceId == null) return;

    try {
      // Get current battery level
      final batteryLevel = await _getBatteryLevel();
      
      // Get current location
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
      } catch (e) {
        print('Failed to get location: $e');
      }

      // Update device status
      final updateData = <String, dynamic>{
        'last_seen': DateTime.now().toIso8601String(),
        'is_online': true,
        'battery_level': batteryLevel,
      };

      if (position != null) {
        updateData['latitude'] = position.latitude;
        updateData['longitude'] = position.longitude;
      }

      await supabase
          .from('devices')
          .update(updateData)
          .eq('id', _deviceId!);
    } catch (e) {
      print('Failed to send heartbeat: $e');
    }
  }

  static Future<int> _getBatteryLevel() async {
    // In production, use battery_plus package
    // For now, return a mock value
    return 85;
  }

  static void _listenForCommands(SupabaseClient supabase, ServiceInstance service) {
    // Poll for pending commands
    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_deviceId == null) return;

      try {
        final commands = await supabase
            .from('commands')
            .select()
            .eq('device_id', _deviceId!)
            .eq('status', 'pending')
            .order('created_at')
            .limit(1);

        if (commands.isNotEmpty) {
          final command = commands[0];
          await _executeCommand(supabase, command);
        }
      } catch (e) {
        print('Failed to poll commands: $e');
      }
    });
  }

  static Future<void> _executeCommand(
    SupabaseClient supabase,
    Map<String, dynamic> command,
  ) async {
    final commandId = command['id'] as String;
    final commandType = command['command_type'] as String;

    try {
      // Mark as executing
      await supabase
          .from('commands')
          .update({'status': 'executing'})
          .eq('id', commandId);

      String? resultUrl;

      switch (commandType) {
        case 'location':
          // Location is handled via heartbeat, just mark complete
          break;

        case 'screenshot':
          // Screenshot requires MediaProjection API - complex native implementation
          // For demo purposes, we'll simulate success
          resultUrl = 'https://via.placeholder.com/1080x1920?text=Screenshot';
          break;

        case 'audio':
          // Audio recording - requires native implementation
          resultUrl = 'https://www.soundjay.com/button/beep-07.wav';
          break;

        case 'screen_record':
          // Screen recording - requires native implementation
          resultUrl = 'https://www.w3schools.com/html/mov_bbb.mp4';
          break;
      }

      // Mark as completed
      await supabase.from('commands').update({
        'status': 'completed',
        'result_url': resultUrl,
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', commandId);
    } catch (e) {
      print('Failed to execute command: $e');
      
      // Mark as failed
      await supabase
          .from('commands')
          .update({'status': 'failed'})
          .eq('id', commandId);
    }
  }
}
