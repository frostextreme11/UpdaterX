package com.updaterx.updaterx

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.updaterx/capture"
    private val MEDIA_PROJECTION_REQUEST_CODE = 1001
    
    private var pendingResult: MethodChannel.Result? = null
    private lateinit var captureHelper: CaptureHelper
    private lateinit var audioRecorder: AudioRecorderHelper

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        captureHelper = CaptureHelper(this)
        audioRecorder = AudioRecorderHelper(this)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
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
                    requestMediaProjectionPermission(result)
                }
                "getBatteryLevel" -> {
                    val level = BatteryHelper.getBatteryLevel(this)
                    result.success(level)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun handleScreenshotRequest(result: MethodChannel.Result) {
        if (captureHelper.hasMediaProjection()) {
            captureHelper.takeScreenshot { filePath ->
                runOnUiThread {
                    if (filePath != null) {
                        result.success(filePath)
                    } else {
                        result.error("SCREENSHOT_FAILED", "Failed to capture screenshot", null)
                    }
                }
            }
        } else {
            pendingResult = result
            requestMediaProjectionPermission(null)
        }
    }

    private fun handleAudioRecording(durationSeconds: Int, result: MethodChannel.Result) {
        audioRecorder.startRecording(durationSeconds) { filePath ->
            runOnUiThread {
                if (filePath != null) {
                    result.success(filePath)
                } else {
                    result.error("AUDIO_FAILED", "Failed to record audio", null)
                }
            }
        }
    }

    private fun handleScreenRecording(durationSeconds: Int, result: MethodChannel.Result) {
        if (captureHelper.hasMediaProjection()) {
            captureHelper.startScreenRecording(durationSeconds) { filePath ->
                runOnUiThread {
                    if (filePath != null) {
                        result.success(filePath)
                    } else {
                        result.error("SCREEN_RECORD_FAILED", "Failed to record screen", null)
                    }
                }
            }
        } else {
            pendingResult = result
            requestMediaProjectionPermission(null)
        }
    }

    private fun requestMediaProjectionPermission(result: MethodChannel.Result?) {
        if (result != null) {
            pendingResult = result
        }
        val mediaProjectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        startActivityForResult(
            mediaProjectionManager.createScreenCaptureIntent(),
            MEDIA_PROJECTION_REQUEST_CODE
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                captureHelper.setMediaProjection(resultCode, data)
                pendingResult?.success(true)
            } else {
                pendingResult?.error("PERMISSION_DENIED", "Media projection permission denied", null)
            }
            pendingResult = null
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        captureHelper.release()
        audioRecorder.release()
    }
}
