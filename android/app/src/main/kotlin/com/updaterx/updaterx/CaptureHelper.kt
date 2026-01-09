package com.updaterx.updaterx

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.MediaRecorder
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.*

class CaptureHelper(private val activity: Activity) {
    
    private val TAG = "CaptureHelper"
    
    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false
    private var currentOutputFile: File? = null
    
    private var resultCode: Int = 0
    private var resultData: Intent? = null
    
    private val handler = Handler(Looper.getMainLooper())
    
    private val screenWidth: Int
    private val screenHeight: Int
    private val screenDensity: Int
    
    init {
        val windowManager = activity.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windowManager.defaultDisplay.getMetrics(metrics)
        screenWidth = metrics.widthPixels
        screenHeight = metrics.heightPixels
        screenDensity = metrics.densityDpi
        Log.d(TAG, "Screen: ${screenWidth}x${screenHeight}, density: $screenDensity")
    }
    
    fun hasMediaProjection(): Boolean {
        val has = mediaProjection != null
        Log.d(TAG, "hasMediaProjection: $has")
        return has
    }
    
    fun setMediaProjection(resultCode: Int, data: Intent) {
        Log.d(TAG, "setMediaProjection called with resultCode: $resultCode")
        this.resultCode = resultCode
        this.resultData = data
        
        try {
            val manager = activity.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            mediaProjection = manager.getMediaProjection(resultCode, data)
            Log.d(TAG, "MediaProjection created: ${mediaProjection != null}")
        } catch (e: Exception) {
            Log.e(TAG, "Error creating MediaProjection: ${e.message}", e)
        }
    }
    
    fun takeScreenshot(callback: (String?) -> Unit) {
        Log.d(TAG, "takeScreenshot called, hasMediaProjection: ${hasMediaProjection()}")
        
        if (mediaProjection == null) {
            Log.e(TAG, "No MediaProjection available")
            callback(null)
            return
        }
        
        try {
            imageReader = ImageReader.newInstance(
                screenWidth, screenHeight,
                PixelFormat.RGBA_8888, 2
            )
            Log.d(TAG, "ImageReader created")
            
            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenCapture",
                screenWidth, screenHeight, screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader?.surface, null, null
            )
            Log.d(TAG, "VirtualDisplay created: ${virtualDisplay != null}")
            
            // Small delay to ensure the display is captured
            handler.postDelayed({
                captureImage(callback)
            }, 500)
            
        } catch (e: Exception) {
            Log.e(TAG, "Error setting up screenshot: ${e.message}", e)
            callback(null)
        }
    }
    
    private fun captureImage(callback: (String?) -> Unit) {
        Log.d(TAG, "captureImage called")
        try {
            val image: Image? = imageReader?.acquireLatestImage()
            Log.d(TAG, "Image acquired: ${image != null}")
            
            if (image != null) {
                val planes = image.planes
                val buffer = planes[0].buffer
                val pixelStride = planes[0].pixelStride
                val rowStride = planes[0].rowStride
                val rowPadding = rowStride - pixelStride * screenWidth
                
                Log.d(TAG, "Image planes: ${planes.size}, rowStride: $rowStride, pixelStride: $pixelStride")
                
                val bitmap = Bitmap.createBitmap(
                    screenWidth + rowPadding / pixelStride,
                    screenHeight,
                    Bitmap.Config.ARGB_8888
                )
                bitmap.copyPixelsFromBuffer(buffer)
                
                image.close()
                
                // Crop to exact screen size
                val croppedBitmap = Bitmap.createBitmap(bitmap, 0, 0, screenWidth, screenHeight)
                bitmap.recycle()
                
                // Save to file
                val filePath = saveBitmapToFile(croppedBitmap)
                Log.d(TAG, "Screenshot saved to: $filePath")
                croppedBitmap.recycle()
                
                cleanupScreenCapture()
                callback(filePath)
            } else {
                Log.e(TAG, "Failed to acquire image")
                cleanupScreenCapture()
                callback(null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error capturing image: ${e.message}", e)
            cleanupScreenCapture()
            callback(null)
        }
    }
    
    private fun saveBitmapToFile(bitmap: Bitmap): String? {
        return try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "screenshot_$timestamp.png"
            // Use cache directory for better compatibility
            val file = File(activity.cacheDir, fileName)
            
            Log.d(TAG, "Saving bitmap to: ${file.absolutePath}")
            
            FileOutputStream(file).use { out ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            }
            
            Log.d(TAG, "File saved, size: ${file.length()} bytes")
            file.absolutePath
        } catch (e: Exception) {
            Log.e(TAG, "Error saving bitmap: ${e.message}", e)
            null
        }
    }
    
    private fun cleanupScreenCapture() {
        Log.d(TAG, "cleanupScreenCapture called")
        virtualDisplay?.release()
        virtualDisplay = null
        imageReader?.close()
        imageReader = null
    }
    
    fun startScreenRecording(durationSeconds: Int, callback: (String?) -> Unit) {
        Log.d(TAG, "startScreenRecording called, duration: $durationSeconds, hasMediaProjection: ${hasMediaProjection()}")
        
        if (mediaProjection == null || isRecording) {
            Log.e(TAG, "Cannot start recording: mediaProjection=${mediaProjection != null}, isRecording=$isRecording")
            callback(null)
            return
        }
        
        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "screenrecord_$timestamp.mp4"
            // Use cache directory for better compatibility
            currentOutputFile = File(activity.cacheDir, fileName)
            
            Log.d(TAG, "Recording to: ${currentOutputFile?.absolutePath}")
            
            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(activity)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            
            mediaRecorder?.apply {
                setVideoSource(MediaRecorder.VideoSource.SURFACE)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setVideoEncoder(MediaRecorder.VideoEncoder.H264)
                setVideoSize(screenWidth, screenHeight)
                setVideoFrameRate(30)
                setVideoEncodingBitRate(6000000)
                setOutputFile(currentOutputFile?.absolutePath)
                prepare()
            }
            
            Log.d(TAG, "MediaRecorder prepared")
            
            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenRecording",
                screenWidth, screenHeight, screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                mediaRecorder?.surface, null, null
            )
            
            Log.d(TAG, "VirtualDisplay for recording created: ${virtualDisplay != null}")
            
            mediaRecorder?.start()
            isRecording = true
            Log.d(TAG, "Recording started")
            
            // Stop recording after duration
            handler.postDelayed({
                Log.d(TAG, "Duration elapsed, stopping recording")
                stopScreenRecording(callback)
            }, (durationSeconds * 1000).toLong())
            
        } catch (e: Exception) {
            Log.e(TAG, "Error starting screen recording: ${e.message}", e)
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun stopScreenRecording(callback: (String?) -> Unit) {
        Log.d(TAG, "stopScreenRecording called, isRecording: $isRecording")
        
        if (!isRecording) {
            Log.e(TAG, "Not recording")
            callback(null)
            return
        }
        
        try {
            mediaRecorder?.stop()
            mediaRecorder?.reset()
            
            val filePath = currentOutputFile?.absolutePath
            val fileSize = currentOutputFile?.length() ?: 0
            Log.d(TAG, "Recording stopped, file: $filePath, size: $fileSize bytes")
            
            cleanupRecording()
            
            if (fileSize > 0) {
                callback(filePath)
            } else {
                Log.e(TAG, "Recording file is empty")
                callback(null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping screen recording: ${e.message}", e)
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun cleanupRecording() {
        Log.d(TAG, "cleanupRecording called")
        isRecording = false
        mediaRecorder?.release()
        mediaRecorder = null
        virtualDisplay?.release()
        virtualDisplay = null
        currentOutputFile = null
    }
    
    fun release() {
        Log.d(TAG, "release called")
        cleanupScreenCapture()
        cleanupRecording()
        mediaProjection?.stop()
        mediaProjection = null
    }
}
