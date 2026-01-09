package com.updaterx.updaterx

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val TAG = "MainActivity"
    private val CHANNEL = "com.updaterx/capture"
    private val MEDIA_PROJECTION_REQUEST_CODE = 1001
    
    private var pendingResult: MethodChannel.Result? = null
    private var pendingAction: String? = null
    private var pendingDuration: Int = 10
    private lateinit var captureHelper: CaptureHelper
    private lateinit var audioRecorder: AudioRecorderHelper

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        captureHelper = CaptureHelper(this)
        audioRecorder = AudioRecorderHelper(this)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            Log.d(TAG, "Method called: ${call.method}")
            try {
                when (call.method) {
                    "takeScreenshot" -> {
                        handleScreenshotRequest(result)
                    }
                    "startAudioRecording" -> {
                        val duration = call.argument<Int>("duration") ?: 10
                        handleAudioRecording(duration, result)
                    }
                    "startScreenRecording" -> {
                        val duration = call.argument<Int>("duration") ?: 10
                        handleScreenRecording(duration, result)
                    }
                    "requestMediaProjection" -> {
                        requestMediaProjectionPermission(result, null, 0)
                    }
                    "getBatteryLevel" -> {
                        val level = BatteryHelper.getBatteryLevel(this)
                        result.success(level)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error handling method ${call.method}: ${e.message}", e)
                result.error("ERROR", e.message, null)
            }
        }
    }

    private fun handleScreenshotRequest(result: MethodChannel.Result) {
        Log.d(TAG, "handleScreenshotRequest - hasMediaProjection: ${captureHelper.hasMediaProjection()}")
        
        // Start foreground service for media projection
        MediaProjectionService.start(this)
        
        if (captureHelper.hasMediaProjection()) {
            try {
                captureHelper.takeScreenshot { filePath ->
                    runOnUiThread {
                        Log.d(TAG, "Screenshot result: $filePath")
                        result.success(filePath)
                        // Stop the service after capture
                        MediaProjectionService.stop(this)
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Screenshot exception: ${e.message}", e)
                result.success(null)
                MediaProjectionService.stop(this)
            }
        } else {
            // Need to request permission first
            requestMediaProjectionPermission(result, "screenshot", 0)
        }
    }

    private fun handleAudioRecording(durationSeconds: Int, result: MethodChannel.Result) {
        Log.d(TAG, "handleAudioRecording - duration: $durationSeconds")
        try {
            audioRecorder.startRecording(durationSeconds) { filePath ->
                runOnUiThread {
                    Log.d(TAG, "Audio recording result: $filePath")
                    result.success(filePath)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Audio recording exception: ${e.message}", e)
            result.success(null)
        }
    }

    private fun handleScreenRecording(durationSeconds: Int, result: MethodChannel.Result) {
        Log.d(TAG, "handleScreenRecording - duration: $durationSeconds, hasMediaProjection: ${captureHelper.hasMediaProjection()}")
        
        // Start foreground service for media projection
        MediaProjectionService.start(this)
        
        if (captureHelper.hasMediaProjection()) {
            try {
                captureHelper.startScreenRecording(durationSeconds) { filePath ->
                    runOnUiThread {
                        Log.d(TAG, "Screen recording result: $filePath")
                        result.success(filePath)
                        // Stop the service after capture
                        MediaProjectionService.stop(this)
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Screen recording exception: ${e.message}", e)
                result.success(null)
                MediaProjectionService.stop(this)
            }
        } else {
            // Need to request permission first
            requestMediaProjectionPermission(result, "screenRecord", durationSeconds)
        }
    }

    private fun requestMediaProjectionPermission(result: MethodChannel.Result?, action: String?, duration: Int) {
        Log.d(TAG, "requestMediaProjectionPermission - action: $action")
        
        // Start foreground service BEFORE requesting permission
        MediaProjectionService.start(this)
        
        pendingResult = result
        pendingAction = action
        pendingDuration = duration
        
        try {
            val mediaProjectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            startActivityForResult(
                mediaProjectionManager.createScreenCaptureIntent(),
                MEDIA_PROJECTION_REQUEST_CODE
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error requesting media projection: ${e.message}", e)
            result?.success(null)
            pendingResult = null
            MediaProjectionService.stop(this)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        Log.d(TAG, "onActivityResult - requestCode: $requestCode, resultCode: $resultCode")
        
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Log.d(TAG, "Media projection permission granted")
                
                try {
                    captureHelper.setMediaProjection(resultCode, data)
                    
                    // Execute pending action if any
                    when (pendingAction) {
                        "screenshot" -> {
                            pendingResult?.let { 
                                captureHelper.takeScreenshot { filePath ->
                                    runOnUiThread {
                                        it.success(filePath)
                                        MediaProjectionService.stop(this)
                                    }
                                }
                            }
                        }
                        "screenRecord" -> {
                            pendingResult?.let { 
                                captureHelper.startScreenRecording(pendingDuration) { filePath ->
                                    runOnUiThread {
                                        it.success(filePath)
                                        MediaProjectionService.stop(this)
                                    }
                                }
                            }
                        }
                        else -> {
                            pendingResult?.success(true)
                            MediaProjectionService.stop(this)
                        }
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Error in onActivityResult: ${e.message}", e)
                    pendingResult?.success(null)
                    MediaProjectionService.stop(this)
                }
            } else {
                Log.d(TAG, "Media projection permission denied")
                pendingResult?.success(null)
                MediaProjectionService.stop(this)
            }
            pendingResult = null
            pendingAction = null
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            captureHelper.release()
            audioRecorder.release()
            MediaProjectionService.stop(this)
        } catch (e: Exception) {
            Log.e(TAG, "Error in onDestroy: ${e.message}", e)
        }
    }
}
