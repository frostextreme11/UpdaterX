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
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.util.DisplayMetrics
import android.view.WindowManager
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.*

class CaptureHelper(private val activity: Activity) {
    
    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false
    
    private var resultCode: Int = 0
    private var resultData: Intent? = null
    
    private val handler = Handler(Looper.getMainLooper())
    
    private val screenWidth: Int
    private val screenHeight: Int
    private val screenDensity: Int
    
    init {
        val windowManager = activity.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        windowManager.defaultDisplay.getMetrics(metrics)
        screenWidth = metrics.widthPixels
        screenHeight = metrics.heightPixels
        screenDensity = metrics.densityDpi
    }
    
    fun hasMediaProjection(): Boolean = mediaProjection != null
    
    fun setMediaProjection(resultCode: Int, data: Intent) {
        this.resultCode = resultCode
        this.resultData = data
        
        val manager = activity.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        mediaProjection = manager.getMediaProjection(resultCode, data)
    }
    
    fun takeScreenshot(callback: (String?) -> Unit) {
        if (mediaProjection == null) {
            callback(null)
            return
        }
        
        try {
            imageReader = ImageReader.newInstance(
                screenWidth, screenHeight,
                PixelFormat.RGBA_8888, 2
            )
            
            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenCapture",
                screenWidth, screenHeight, screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader?.surface, null, null
            )
            
            // Small delay to ensure the display is captured
            handler.postDelayed({
                captureImage(callback)
            }, 500)
            
        } catch (e: Exception) {
            e.printStackTrace()
            callback(null)
        }
    }
    
    private fun captureImage(callback: (String?) -> Unit) {
        try {
            val image: Image? = imageReader?.acquireLatestImage()
            if (image != null) {
                val planes = image.planes
                val buffer = planes[0].buffer
                val pixelStride = planes[0].pixelStride
                val rowStride = planes[0].rowStride
                val rowPadding = rowStride - pixelStride * screenWidth
                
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
                croppedBitmap.recycle()
                
                cleanupScreenCapture()
                callback(filePath)
            } else {
                cleanupScreenCapture()
                callback(null)
            }
        } catch (e: Exception) {
            e.printStackTrace()
            cleanupScreenCapture()
            callback(null)
        }
    }
    
    private fun saveBitmapToFile(bitmap: Bitmap): String? {
        return try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "screenshot_$timestamp.png"
            val file = File(activity.getExternalFilesDir(Environment.DIRECTORY_PICTURES), fileName)
            
            FileOutputStream(file).use { out ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            }
            
            file.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }
    
    private fun cleanupScreenCapture() {
        virtualDisplay?.release()
        virtualDisplay = null
        imageReader?.close()
        imageReader = null
    }
    
    fun startScreenRecording(durationSeconds: Int, callback: (String?) -> Unit) {
        if (mediaProjection == null || isRecording) {
            callback(null)
            return
        }
        
        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "screenrecord_$timestamp.mp4"
            val file = File(activity.getExternalFilesDir(Environment.DIRECTORY_MOVIES), fileName)
            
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
                setOutputFile(file.absolutePath)
                prepare()
            }
            
            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenRecording",
                screenWidth, screenHeight, screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                mediaRecorder?.surface, null, null
            )
            
            mediaRecorder?.start()
            isRecording = true
            
            // Stop recording after duration
            handler.postDelayed({
                stopScreenRecording { filePath ->
                    callback(filePath ?: file.absolutePath)
                }
            }, (durationSeconds * 1000).toLong())
            
        } catch (e: Exception) {
            e.printStackTrace()
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun stopScreenRecording(callback: (String?) -> Unit) {
        if (!isRecording) {
            callback(null)
            return
        }
        
        try {
            mediaRecorder?.stop()
            mediaRecorder?.reset()
            
            val file = mediaRecorder?.let {
                // Get the output file path
                activity.getExternalFilesDir(Environment.DIRECTORY_MOVIES)?.listFiles()
                    ?.filter { it.name.startsWith("screenrecord_") }
                    ?.maxByOrNull { it.lastModified() }
            }
            
            cleanupRecording()
            callback(file?.absolutePath)
        } catch (e: Exception) {
            e.printStackTrace()
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun cleanupRecording() {
        isRecording = false
        mediaRecorder?.release()
        mediaRecorder = null
        virtualDisplay?.release()
        virtualDisplay = null
    }
    
    fun release() {
        cleanupScreenCapture()
        cleanupRecording()
        mediaProjection?.stop()
        mediaProjection = null
    }
}
