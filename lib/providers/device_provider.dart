import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/device_model.dart';
import '../models/command_model.dart';
import '../services/capture_service.dart';

/// Status of an active command on a device
class ActiveCommand {
  final String commandId;
  final CommandType type;
  final DateTime startedAt;
  String status; // 'pending', 'executing', 'completed', 'failed'
  String? resultUrl;
  String? errorMessage;

  ActiveCommand({
    required this.commandId,
    required this.type,
    required this.startedAt,
    this.status = 'pending',
    this.resultUrl,
    this.errorMessage,
  });

  String get displayStatus {
    switch (status) {
      case 'pending':
        return _getActionVerb(type);
      case 'executing':
        return _getActionVerb(type);
      case 'completed':
        return 'Completed';
      case 'failed':
        return errorMessage ?? 'Failed';
      default:
        return status;
    }
  }

  String _getActionVerb(CommandType type) {
    switch (type) {
      case CommandType.screenshot:
        return 'Taking screenshot...';
      case CommandType.audio:
        return 'Recording audio...';
      case CommandType.screenRecord:
        return 'Recording screen...';
      case CommandType.location:
        return 'Getting location...';
      case CommandType.frontCamera:
        return 'Capturing front camera...';
      case CommandType.rearCamera:
        return 'Capturing rear camera...';
    }
  }

  bool get isActive => status == 'pending' || status == 'executing';
  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
}

class DeviceProvider extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  List<DeviceModel> _devices = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _deviceSubscription;
  
  // Track active commands per device
  final Map<String, ActiveCommand> _activeCommands = {};

  List<DeviceModel> get devices => _devices;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get deviceCount => _devices.length;
  int get onlineDeviceCount => _devices.where((d) => d.isOnline).length;

  /// Get active command for a specific device
  ActiveCommand? getActiveCommand(String deviceId) => _activeCommands[deviceId];

  /// Check if device has an active command
  bool hasActiveCommand(String deviceId) {
    final cmd = _activeCommands[deviceId];
    return cmd != null && cmd.isActive;
  }

  Future<void> initialize() async {
    await loadDevices();
    _subscribeToDevices();
  }

  void _subscribeToDevices() {
    _deviceSubscription?.cancel();
    _deviceSubscription = _supabase
        .from('devices')
        .stream(primaryKey: ['id'])
        .listen((data) {
          _devices = data.map((json) => DeviceModel.fromJson(json)).toList();
          notifyListeners();
        });
  }

  Future<void> loadDevices() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Optimized query - fetches all needed data in single request
      final response = await _supabase
          .from('devices')
          .select()
          .order('last_seen', ascending: false);

      _devices = (response as List)
          .map((json) => DeviceModel.fromJson(json))
          .toList();
    } catch (e) {
      _error = 'Failed to load devices: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateDeviceName(String deviceId, String newName) async {
    try {
      await _supabase
          .from('devices')
          .update({'custom_name': newName})
          .eq('id', deviceId);
      
      // Update local state
      final index = _devices.indexWhere((d) => d.id == deviceId);
      if (index != -1) {
        _devices[index] = _devices[index].copyWith(customName: newName);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Failed to update device name: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Execute a command locally using native capture (for current device)
  /// Returns the result URL after upload to Supabase storage
  Future<String?> executeLocalCommand(CommandType type, {int duration = 10}) async {
    try {
      String? resultUrl;
      
      switch (type) {
        case CommandType.screenshot:
          // Request permission first if needed
          await CaptureService.requestMediaProjectionPermission();
          resultUrl = await CaptureService.takeScreenshotAndUpload();
          break;
          
        case CommandType.audio:
          resultUrl = await CaptureService.recordAudioAndUpload(durationSeconds: duration);
          break;
          
        case CommandType.screenRecord:
          // Request permission first if needed
          await CaptureService.requestMediaProjectionPermission();
          resultUrl = await CaptureService.recordScreenAndUpload(durationSeconds: duration);
          break;
          
        case CommandType.frontCamera:
          resultUrl = await CaptureService.takePictureAndUpload(useFrontCamera: true);
          break;
          
        case CommandType.rearCamera:
          resultUrl = await CaptureService.takePictureAndUpload(useFrontCamera: false);
          break;
          
        case CommandType.location:
          // Location is handled via GPS, no capture needed
          break;
      }
      
      return resultUrl;
    } catch (e) {
      _error = 'Failed to execute command: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  /// Send a command to a device and track status inline (no dialog)
  Future<void> sendCommandAsync(String deviceId, CommandType type, {int? duration}) async {
    // Don't send if already executing
    if (hasActiveCommand(deviceId)) {
      return;
    }

    // Create command in database
    final command = await _sendCommandToDatabase(deviceId, type, duration: duration);
    if (command == null) {
      // Show error briefly
      _activeCommands[deviceId] = ActiveCommand(
        commandId: '',
        type: type,
        startedAt: DateTime.now(),
        status: 'failed',
        errorMessage: 'Failed to send',
      );
      notifyListeners();
      _scheduleCommandRemoval(deviceId);
      return;
    }

    // Track active command
    _activeCommands[deviceId] = ActiveCommand(
      commandId: command.id,
      type: type,
      startedAt: DateTime.now(),
      status: 'executing',
    );
    notifyListeners();

    // Poll for result in background
    _pollForResult(deviceId, command.id, type);
  }

  Future<CommandModel?> _sendCommandToDatabase(String deviceId, CommandType type, {int? duration}) async {
    try {
      final command = {
        'device_id': deviceId,
        'command_type': type.value,
        'duration': duration ?? 10,
      };

      final response = await _supabase
          .from('commands')
          .insert(command)
          .select()
          .single();

      return CommandModel.fromJson(response);
    } catch (e) {
      debugPrint('Failed to send command: $e');
      return null;
    }
  }

  void _pollForResult(String deviceId, String commandId, CommandType type) async {
    const timeout = Duration(seconds: 90);
    const pollInterval = Duration(seconds: 2);
    final startTime = DateTime.now();

    while (DateTime.now().difference(startTime) < timeout) {
      try {
        final response = await _supabase
            .from('commands')
            .select()
            .eq('id', commandId)
            .single();

        final command = CommandModel.fromJson(response);

        if (command.isCompleted) {
          // Success - update status briefly then remove
          final activeCmd = _activeCommands[deviceId];
          if (activeCmd != null && activeCmd.commandId == commandId) {
            activeCmd.status = 'completed';
            activeCmd.resultUrl = command.resultUrl;
            notifyListeners();
          }
          _scheduleCommandRemoval(deviceId);
          return;
        }

        if (command.hasFailed) {
          // Failure - show error briefly then remove
          final activeCmd = _activeCommands[deviceId];
          if (activeCmd != null && activeCmd.commandId == commandId) {
            activeCmd.status = 'failed';
            activeCmd.errorMessage = 'Command failed';
            notifyListeners();
          }
          _scheduleCommandRemoval(deviceId);
          return;
        }
      } catch (e) {
        debugPrint('Poll error: $e');
      }

      await Future.delayed(pollInterval);
    }

    // Timeout
    final activeCmd = _activeCommands[deviceId];
    if (activeCmd != null && activeCmd.commandId == commandId) {
      activeCmd.status = 'failed';
      activeCmd.errorMessage = 'Timeout';
      notifyListeners();
    }
    _scheduleCommandRemoval(deviceId);
  }

  void _scheduleCommandRemoval(String deviceId) {
    Future.delayed(const Duration(seconds: 3), () {
      _activeCommands.remove(deviceId);
      notifyListeners();
    });
  }

  /// Get completed command result (if available)
  String? getCommandResult(String deviceId) {
    final cmd = _activeCommands[deviceId];
    if (cmd != null && cmd.isCompleted) {
      return cmd.resultUrl;
    }
    return null;
  }

  /// Send a remote command to a device (stored in database for the device to pick up)
  Future<CommandModel?> sendCommand(String deviceId, CommandType type, {int? duration}) async {
    try {
      final command = {
        'device_id': deviceId,
        'command_type': type.value,
        'duration': duration ?? 10,
      };

      final response = await _supabase
          .from('commands')
          .insert(command)
          .select()
          .single();

      return CommandModel.fromJson(response);
    } catch (e) {
      _error = 'Failed to send command: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  /// Update command result in database
  Future<void> updateCommandResult(String commandId, String? resultUrl, {bool success = true}) async {
    try {
      await _supabase.from('commands').update({
        'status': success ? 'completed' : 'failed',
        'result_url': resultUrl,
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', commandId);
    } catch (e) {
      debugPrint('Failed to update command result: $e');
    }
  }

  Future<CommandModel?> waitForCommandResult(String commandId, {Duration timeout = const Duration(seconds: 60)}) async {
    final startTime = DateTime.now();
    
    while (DateTime.now().difference(startTime) < timeout) {
      try {
        final response = await _supabase
            .from('commands')
            .select()
            .eq('id', commandId)
            .single();

        final command = CommandModel.fromJson(response);
        
        if (command.isCompleted || command.hasFailed) {
          return command;
        }
      } catch (e) {
        // Continue polling
      }
      
      await Future.delayed(const Duration(seconds: 2));
    }
    
    return null;
  }

  Future<List<CommandModel>> getDeviceCommands(String deviceId) async {
    try {
      final response = await _supabase
          .from('commands')
          .select()
          .eq('device_id', deviceId)
          .order('created_at', ascending: false)
          .limit(20);

      return (response as List)
          .map((json) => CommandModel.fromJson(json))
          .toList();
    } catch (e) {
      _error = 'Failed to load commands: ${e.toString()}';
      notifyListeners();
      return [];
    }
  }

  DeviceModel? getDeviceById(String id) {
    try {
      return _devices.firstWhere((d) => d.id == id);
    } catch (e) {
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _deviceSubscription?.cancel();
    super.dispose();
  }
}
