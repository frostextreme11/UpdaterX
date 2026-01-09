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
        if (captureHelper.hasMediaProjection()) {
            try {
                captureHelper.takeScreenshot { filePath ->
                    runOnUiThread {
                        Log.d(TAG, "Screenshot result: $filePath")
                        if (filePath != null) {
                            result.success(filePath)
                        } else {
                            result.success(null) // Return null instead of error
                        }
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Screenshot exception: ${e.message}", e)
                result.success(null)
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
                    if (filePath != null) {
                        result.success(filePath)
                    } else {
                        result.success(null) // Return null instead of error
                    }
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Audio recording exception: ${e.message}", e)
            result.success(null)
        }
    }

    private fun handleScreenRecording(durationSeconds: Int, result: MethodChannel.Result) {
        Log.d(TAG, "handleScreenRecording - duration: $durationSeconds, hasMediaProjection: ${captureHelper.hasMediaProjection()}")
        if (captureHelper.hasMediaProjection()) {
            try {
                captureHelper.startScreenRecording(durationSeconds) { filePath ->
                    runOnUiThread {
                        Log.d(TAG, "Screen recording result: $filePath")
                        if (filePath != null) {
                            result.success(filePath)
                        } else {
                            result.success(null) // Return null instead of error
                        }
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Screen recording exception: ${e.message}", e)
                result.success(null)
            }
        } else {
            // Need to request permission first
            requestMediaProjectionPermission(result, "screenRecord", durationSeconds)
        }
    }

    private fun requestMediaProjectionPermission(result: MethodChannel.Result?, action: String?, duration: Int) {
        Log.d(TAG, "requestMediaProjectionPermission - action: $action")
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
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        Log.d(TAG, "onActivityResult - requestCode: $requestCode, resultCode: $resultCode")
        
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Log.d(TAG, "Media projection permission granted")
                captureHelper.setMediaProjection(resultCode, data)
                
                // Execute pending action if any
                when (pendingAction) {
                    "screenshot" -> {
                        pendingResult?.let { handleScreenshotRequest(it) }
                    }
                    "screenRecord" -> {
                        pendingResult?.let { handleScreenRecording(pendingDuration, it) }
                    }
                    else -> {
                        pendingResult?.success(true)
                    }
                }
            } else {
                Log.d(TAG, "Media projection permission denied")
                pendingResult?.success(null)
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
        } catch (e: Exception) {
            Log.e(TAG, "Error in onDestroy: ${e.message}", e)
        }
    }
}
