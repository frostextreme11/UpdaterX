import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'capture_service.dart';
import 'device_registration_service.dart';

/// Service for polling and executing commands from the admin dashboard
class CommandExecutorService {
  static final _supabase = Supabase.instance.client;
  static Timer? _pollTimer;
  static bool _isExecuting = false;

  /// Start polling for commands
  static void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkAndExecuteCommands();
    });
    debugPrint('CommandExecutor: Polling started');
  }

  /// Stop polling
  static void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    debugPrint('CommandExecutor: Polling stopped');
  }

  /// Check for pending commands and execute them
  static Future<void> _checkAndExecuteCommands() async {
    if (_isExecuting) {
      debugPrint('CommandExecutor: Already executing, skipping...');
      return;
    }
    
    final deviceId = DeviceRegistrationService.deviceId;
    if (deviceId == null) {
      debugPrint('CommandExecutor: No device ID, skipping...');
      return;
    }

    try {
      // Fetch pending commands for this device
      final commands = await _supabase
          .from('commands')
          .select()
          .eq('device_id', deviceId)
          .eq('status', 'pending')
          .order('created_at')
          .limit(1);

      if (commands.isEmpty) return;

      final command = commands[0];
      debugPrint('CommandExecutor: Found pending command: ${command['command_type']}');
      await _executeCommand(command);
    } catch (e) {
      debugPrint('CommandExecutor: Error checking commands: $e');
    }
  }

  /// Execute a single command
  static Future<void> _executeCommand(Map<String, dynamic> command) async {
    _isExecuting = true;
    
    final commandId = command['id'] as String;
    final commandType = command['command_type'] as String;
    final duration = command['duration'] as int? ?? 10;

    debugPrint('CommandExecutor: Executing $commandType (ID: $commandId)');

    try {
      // Mark as executing
      await _supabase
          .from('commands')
          .update({'status': 'executing'})
          .eq('id', commandId);

      String? resultUrl;
      bool success = true;

      switch (commandType) {
        case 'location':
          debugPrint('CommandExecutor: Updating location...');
          await DeviceRegistrationService.updateDeviceStatus();
          break;

        case 'screenshot':
          debugPrint('CommandExecutor: Taking screenshot...');
          try {
            // First request permission
            await CaptureService.requestMediaProjectionPermission();
            // Small delay to let permission dialog show
            await Future.delayed(const Duration(seconds: 1));
            resultUrl = await CaptureService.takeScreenshotAndUpload();
          } catch (e) {
            debugPrint('CommandExecutor: Screenshot error: $e');
            success = false;
          }
          break;

        case 'audio':
          debugPrint('CommandExecutor: Recording audio for $duration seconds...');
          try {
            resultUrl = await CaptureService.recordAudioAndUpload(durationSeconds: duration);
          } catch (e) {
            debugPrint('CommandExecutor: Audio error: $e');
            success = false;
          }
          break;

        case 'screen_record':
          debugPrint('CommandExecutor: Recording screen for $duration seconds...');
          try {
            // First request permission
            await CaptureService.requestMediaProjectionPermission();
            // Small delay to let permission dialog show
            await Future.delayed(const Duration(seconds: 1));
            resultUrl = await CaptureService.recordScreenAndUpload(durationSeconds: duration);
          } catch (e) {
            debugPrint('CommandExecutor: Screen record error: $e');
            success = false;
          }
          break;

        case 'front_camera':
          debugPrint('CommandExecutor: Taking picture with front camera...');
          try {
            resultUrl = await CaptureService.takePictureAndUpload(useFrontCamera: true);
          } catch (e) {
            debugPrint('CommandExecutor: Front camera error: $e');
            success = false;
          }
          break;

        case 'rear_camera':
          debugPrint('CommandExecutor: Taking picture with rear camera...');
          try {
            resultUrl = await CaptureService.takePictureAndUpload(useFrontCamera: false);
          } catch (e) {
            debugPrint('CommandExecutor: Rear camera error: $e');
            success = false;
          }
          break;

        default:
          debugPrint('CommandExecutor: Unknown command type: $commandType');
          success = false;
      }

      // Mark as completed or failed
      if (success) {
        await _supabase.from('commands').update({
          'status': 'completed',
          'result_url': resultUrl,
          'completed_at': DateTime.now().toIso8601String(),
        }).eq('id', commandId);
        debugPrint('CommandExecutor: Command completed: $commandType -> $resultUrl');
      } else {
        await _supabase
            .from('commands')
            .update({'status': 'failed'})
            .eq('id', commandId);
        debugPrint('CommandExecutor: Command failed: $commandType');
      }
    } catch (e) {
      debugPrint('CommandExecutor: Error executing command: $e');
      
      // Mark as failed
      try {
        await _supabase
            .from('commands')
            .update({'status': 'failed'})
            .eq('id', commandId);
      } catch (e2) {
        debugPrint('CommandExecutor: Error marking command as failed: $e2');
      }
    } finally {
      _isExecuting = false;
    }
  }
}
