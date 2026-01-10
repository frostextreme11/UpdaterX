package com.updaterx.updaterx

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val TAG = "MainActivity"
    private val CHANNEL = "com.updaterx/capture"
    private val MEDIA_PROJECTION_REQUEST_CODE = 1001
    private val PERMISSION_REQUEST_CODE = 1002
    
    private var pendingResult: MethodChannel.Result? = null
    private var pendingAction: String? = null
    private var pendingDuration: Int = 10
    private var pendingUseFrontCamera: Boolean = false
    private lateinit var captureHelper: CaptureHelper
    private lateinit var audioRecorder: AudioRecorderHelper
    private lateinit var cameraHelper: CameraHelper

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        captureHelper = CaptureHelper(this)
        audioRecorder = AudioRecorderHelper(this)
        cameraHelper = CameraHelper(this)
        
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
                    "takePicture" -> {
                        val useFrontCamera = call.argument<Boolean>("frontCamera") ?: false
                        handleCameraCapture(useFrontCamera, result)
                    }
                    "getBatteryLevel" -> {
                        val level = BatteryHelper.getBatteryLevel(this)
                        result.success(level)
                    }
                    "requestPermissions" -> {
                        requestAllPermissions(result)
                    }
                    "checkPermissions" -> {
                        result.success(checkAllPermissions())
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
    
    private fun checkAllPermissions(): Map<String, Boolean> {
        return mapOf(
            "camera" to (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED),
            "microphone" to (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
            "location" to (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED)
        )
    }
    
    private fun requestAllPermissions(result: MethodChannel.Result) {
        pendingResult = result
        pendingAction = "permissions"
        
        val permissions = mutableListOf(
            Manifest.permission.CAMERA,
            Manifest.permission.RECORD_AUDIO,
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION
        )
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
            permissions.add(Manifest.permission.READ_MEDIA_IMAGES)
            permissions.add(Manifest.permission.READ_MEDIA_AUDIO)
            permissions.add(Manifest.permission.READ_MEDIA_VIDEO)
        }
        
        ActivityCompat.requestPermissions(this, permissions.toTypedArray(), PERMISSION_REQUEST_CODE)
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
        
        if (!audioRecorder.hasPermission()) {
            Log.e(TAG, "No audio permission, requesting...")
            pendingResult = result
            pendingAction = "audio"
            pendingDuration = durationSeconds
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                PERMISSION_REQUEST_CODE
            )
            return
        }
        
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
    
    private fun handleCameraCapture(useFrontCamera: Boolean, result: MethodChannel.Result) {
        Log.d(TAG, "handleCameraCapture - useFrontCamera: $useFrontCamera")
        
        // Start foreground service for camera
        CameraService.start(this)
        
        if (!cameraHelper.hasPermission()) {
            Log.e(TAG, "No camera permission, requesting...")
            pendingResult = result
            pendingAction = "camera"
            pendingUseFrontCamera = useFrontCamera
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.CAMERA),
                PERMISSION_REQUEST_CODE
            )
            return
        }
        
        try {
            cameraHelper.takePicture(useFrontCamera) { filePath ->
                runOnUiThread {
                    Log.d(TAG, "Camera capture result: $filePath")
                    result.success(filePath)
                    CameraService.stop(this)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Camera capture exception: ${e.message}", e)
            result.success(null)
            CameraService.stop(this)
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
    
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        Log.d(TAG, "onRequestPermissionsResult - requestCode: $requestCode")
        
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val allGranted = grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            Log.d(TAG, "Permissions granted: $allGranted")
            
            when (pendingAction) {
                "audio" -> {
                    if (audioRecorder.hasPermission()) {
                        pendingResult?.let { handleAudioRecording(pendingDuration, it) }
                    } else {
                        pendingResult?.success(null)
                    }
                }
                "camera" -> {
                    if (cameraHelper.hasPermission()) {
                        pendingResult?.let { handleCameraCapture(pendingUseFrontCamera, it) }
                    } else {
                        pendingResult?.success(null)
                    }
                }
                "permissions" -> {
                    pendingResult?.success(checkAllPermissions())
                }
                else -> {
                    pendingResult?.success(allGranted)
                }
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
            cameraHelper.release()
            MediaProjectionService.stop(this)
            CameraService.stop(this)
        } catch (e: Exception) {
            Log.e(TAG, "Error in onDestroy: ${e.message}", e)
        }
    }
}
