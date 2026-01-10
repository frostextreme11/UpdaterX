import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;
import '../config/supabase_config.dart';

/// Service for capturing screenshots, audio, and screen recordings
/// using native Android implementation via MethodChannel
class CaptureService {
  static const _channel = MethodChannel('com.updaterx/capture');
  static final _supabase = Supabase.instance.client;

  /// Request media projection permission (required for screenshot and screen recording)
  static Future<bool> requestMediaProjectionPermission() async {
    try {
      final result = await _channel.invokeMethod('requestMediaProjection');
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('Error requesting media projection: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Error requesting media projection: $e');
      return false;
    }
  }

  /// Take a screenshot and upload to Supabase
  /// Returns the public URL of the uploaded screenshot
  static Future<String?> takeScreenshotAndUpload() async {
    try {
      debugPrint('CaptureService: Taking screenshot...');
      
      // Take screenshot using native code
      final String? filePath = await _channel.invokeMethod('takeScreenshot');
      
      if (filePath == null) {
        debugPrint('CaptureService: Screenshot capture returned null');
        return null;
      }

      debugPrint('CaptureService: Screenshot saved to $filePath');

      // Upload to Supabase storage (folder must be 'public' per storage policy)
      final url = await _uploadToStorage(
        filePath: filePath,
        bucket: SupabaseConfig.screenshotsBucket,
        folder: 'public',
      );

      // Delete local file after upload
      _deleteLocalFile(filePath);

      debugPrint('CaptureService: Screenshot uploaded: $url');
      return url;
    } on PlatformException catch (e) {
      debugPrint('CaptureService: PlatformException taking screenshot: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('CaptureService: Error in takeScreenshotAndUpload: $e');
      return null;
    }
  }

  /// Record audio for specified duration and upload to Supabase
  /// Returns the public URL of the uploaded audio file
  static Future<String?> recordAudioAndUpload({int durationSeconds = 10}) async {
    try {
      debugPrint('CaptureService: Recording audio for $durationSeconds seconds...');
      
      // Record audio using native code
      final String? filePath = await _channel.invokeMethod(
        'startAudioRecording',
        {'duration': durationSeconds},
      );

      if (filePath == null) {
        debugPrint('CaptureService: Audio recording returned null');
        return null;
      }

      debugPrint('CaptureService: Audio saved to $filePath');
      
      // Wait a bit for file to be finalized
      await Future.delayed(const Duration(milliseconds: 500));

      // Upload to Supabase storage (folder must be 'public' per storage policy)
      final url = await _uploadToStorage(
        filePath: filePath,
        bucket: SupabaseConfig.audioBucket,
        folder: 'public',
      );

      // Delete local file after upload
      _deleteLocalFile(filePath);

      debugPrint('CaptureService: Audio uploaded: $url');
      return url;
    } on PlatformException catch (e) {
      debugPrint('CaptureService: PlatformException recording audio: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('CaptureService: Error in recordAudioAndUpload: $e');
      return null;
    }
  }

  /// Record screen for specified duration and upload to Supabase
  /// Returns the public URL of the uploaded video file
  static Future<String?> recordScreenAndUpload({int durationSeconds = 10}) async {
    try {
      debugPrint('CaptureService: Recording screen for $durationSeconds seconds...');
      
      // Record screen using native code
      final String? filePath = await _channel.invokeMethod(
        'startScreenRecording',
        {'duration': durationSeconds},
      );

      if (filePath == null) {
        debugPrint('CaptureService: Screen recording returned null');
        return null;
      }

      debugPrint('CaptureService: Screen recording saved to $filePath');
      
      // Wait a bit for file to be finalized
      await Future.delayed(const Duration(milliseconds: 500));

      // Upload to Supabase storage (folder must be 'public' per storage policy)
      final url = await _uploadToStorage(
        filePath: filePath,
        bucket: SupabaseConfig.screenRecordingsBucket,
        folder: 'public',
      );

      // Delete local file after upload
      _deleteLocalFile(filePath);

      debugPrint('CaptureService: Screen recording uploaded: $url');
      return url;
    } on PlatformException catch (e) {
      debugPrint('CaptureService: PlatformException recording screen: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('CaptureService: Error in recordScreenAndUpload: $e');
      return null;
    }
  }

  /// Take a picture with the device camera and upload to Supabase
  /// Returns the public URL of the uploaded image
  static Future<String?> takePictureAndUpload({bool useFrontCamera = false}) async {
    try {
      debugPrint('CaptureService: Taking picture with ${useFrontCamera ? "front" : "rear"} camera...');
      
      // Take picture using native code
      final String? filePath = await _channel.invokeMethod(
        'takePicture',
        {'frontCamera': useFrontCamera},
      );

      if (filePath == null) {
        debugPrint('CaptureService: Camera capture returned null');
        return null;
      }

      debugPrint('CaptureService: Picture saved to $filePath');

      // Upload to Supabase storage (folder must be 'public' per storage policy)
      final url = await _uploadToStorage(
        filePath: filePath,
        bucket: SupabaseConfig.screenshotsBucket, // Reuse screenshots bucket
        folder: 'public',
      );

      // Delete local file after upload
      _deleteLocalFile(filePath);

      debugPrint('CaptureService: Picture uploaded: $url');
      return url;
    } on PlatformException catch (e) {
      debugPrint('CaptureService: PlatformException taking picture: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('CaptureService: Error in takePictureAndUpload: $e');
      return null;
    }
  }

  /// Request all necessary permissions
  static Future<Map<String, bool>> requestPermissions() async {
    try {
      final result = await _channel.invokeMethod('requestPermissions');
      if (result is Map) {
        return Map<String, bool>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      debugPrint('Error requesting permissions: ${e.message}');
      return {};
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return {};
    }
  }

  /// Check current permission status
  static Future<Map<String, bool>> checkPermissions() async {
    try {
      final result = await _channel.invokeMethod('checkPermissions');
      if (result is Map) {
        return Map<String, bool>.from(result);
      }
      return {};
    } on PlatformException catch (e) {
      debugPrint('Error checking permissions: ${e.message}');
      return {};
    } catch (e) {
      debugPrint('Error checking permissions: $e');
      return {};
    }
  }

  /// Get current battery level (0-100)
  static Future<int> getBatteryLevel() async {
    try {
      final int level = await _channel.invokeMethod('getBatteryLevel');
      return level;
    } on PlatformException catch (e) {
      debugPrint('Error getting battery level: ${e.message}');
      return 50; // Default fallback
    } catch (e) {
      debugPrint('Error getting battery level: $e');
      return 50;
    }
  }

  /// Upload file to Supabase Storage
  static Future<String?> _uploadToStorage({
    required String filePath,
    required String bucket,
    required String folder,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('CaptureService: File does not exist: $filePath');
        return null;
      }

      final fileSize = await file.length();
      debugPrint('CaptureService: Uploading file: $filePath (size: $fileSize bytes)');

      final fileName = path.basename(filePath);
      final storagePath = '$folder/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      // Read file as bytes
      final bytes = await file.readAsBytes();
      
      debugPrint('CaptureService: Uploading to $bucket/$storagePath');

      // Upload to Supabase
      await _supabase.storage.from(bucket).uploadBinary(
        storagePath,
        bytes,
        fileOptions: FileOptions(
          cacheControl: '3600',
          upsert: true,
          contentType: _getContentType(filePath),
        ),
      );

      // Get public URL
      final publicUrl = _supabase.storage.from(bucket).getPublicUrl(storagePath);
      
      debugPrint('CaptureService: Upload successful: $publicUrl');
      return publicUrl;
    } catch (e) {
      debugPrint('CaptureService: Error uploading to storage: $e');
      return null;
    }
  }
  
  /// Get content type based on file extension
  static String _getContentType(String filePath) {
    final ext = path.extension(filePath).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.m4a':
        return 'audio/mp4';
      case '.mp3':
        return 'audio/mpeg';
      case '.mp4':
        return 'video/mp4';
      case '.webm':
        return 'video/webm';
      default:
        return 'application/octet-stream';
    }
  }

  /// Delete local file after successful upload
  static void _deleteLocalFile(String filePath) {
    try {
      final file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
        debugPrint('CaptureService: Deleted local file: $filePath');
      }
    } catch (e) {
      debugPrint('CaptureService: Error deleting local file: $e');
    }
  }
}
