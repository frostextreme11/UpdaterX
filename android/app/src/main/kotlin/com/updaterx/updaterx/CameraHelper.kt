package com.updaterx.updaterx

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.*
import android.media.Image
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import android.util.Size
import android.view.Surface
import androidx.core.content.ContextCompat
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.text.SimpleDateFormat
import java.util.*
import java.util.concurrent.Semaphore
import java.util.concurrent.TimeUnit

class CameraHelper(private val context: Context) {
    
    private val TAG = "CameraHelper"
    
    private var cameraDevice: CameraDevice? = null
    private var captureSession: CameraCaptureSession? = null
    private var imageReader: ImageReader? = null
    private var backgroundThread: HandlerThread? = null
    private var backgroundHandler: Handler? = null
    private val cameraOpenCloseLock = Semaphore(1)
    private var pendingCallback: ((String?) -> Unit)? = null
    
    fun hasPermission(): Boolean {
        val hasPermission = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED
        Log.d(TAG, "hasPermission: $hasPermission")
        return hasPermission
    }
    
    fun takePicture(useFrontCamera: Boolean, callback: (String?) -> Unit) {
        Log.d(TAG, "takePicture called, useFrontCamera: $useFrontCamera")
        
        if (!hasPermission()) {
            Log.e(TAG, "No CAMERA permission")
            callback(null)
            return
        }
        
        pendingCallback = callback
        startBackgroundThread()
        
        try {
            val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val cameraId = getCameraId(cameraManager, useFrontCamera)
            
            if (cameraId == null) {
                Log.e(TAG, "No camera found for useFrontCamera: $useFrontCamera")
                finishWithResult(null)
                return
            }
            
            Log.d(TAG, "Using camera ID: $cameraId")
            
            // Get camera characteristics
            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val map = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
            
            // Get reasonable size (not too large to avoid memory issues)
            val sizes = map?.getOutputSizes(ImageFormat.JPEG) ?: arrayOf()
            val size = chooseOptimalSize(sizes)
            
            Log.d(TAG, "Using image size: ${size.width}x${size.height}")
            
            // Create ImageReader
            imageReader = ImageReader.newInstance(size.width, size.height, ImageFormat.JPEG, 2)
            imageReader?.setOnImageAvailableListener({ reader ->
                Log.d(TAG, "Image available")
                backgroundHandler?.post {
                    val image = reader.acquireLatestImage()
                    if (image != null) {
                        val filePath = saveImage(image)
                        image.close()
                        Log.d(TAG, "Image saved: $filePath")
                        finishWithResult(filePath)
                    } else {
                        Log.e(TAG, "Failed to acquire image")
                        finishWithResult(null)
                    }
                }
            }, backgroundHandler)
            
            // Try to acquire lock
            if (!cameraOpenCloseLock.tryAcquire(2500, TimeUnit.MILLISECONDS)) {
                Log.e(TAG, "Timeout waiting for camera lock")
                finishWithResult(null)
                return
            }
            
            // Open camera
            cameraManager.openCamera(cameraId, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    Log.d(TAG, "Camera opened")
                    cameraOpenCloseLock.release()
                    cameraDevice = camera
                    createCaptureSession()
                }
                
                override fun onDisconnected(camera: CameraDevice) {
                    Log.e(TAG, "Camera disconnected")
                    cameraOpenCloseLock.release()
                    camera.close()
                    cameraDevice = null
                    finishWithResult(null)
                }
                
                override fun onError(camera: CameraDevice, error: Int) {
                    Log.e(TAG, "Camera error: $error")
                    cameraOpenCloseLock.release()
                    camera.close()
                    cameraDevice = null
                    finishWithResult(null)
                }
            }, backgroundHandler)
            
        } catch (e: SecurityException) {
            Log.e(TAG, "Security exception: ${e.message}", e)
            finishWithResult(null)
        } catch (e: Exception) {
            Log.e(TAG, "Error taking picture: ${e.message}", e)
            finishWithResult(null)
        }
    }
    
    private fun chooseOptimalSize(sizes: Array<Size>): Size {
        // Target about 2MP for balance between quality and speed
        val targetPixels = 2000000
        
        val sorted = sizes.sortedBy { Math.abs(it.width * it.height - targetPixels) }
        return sorted.firstOrNull() ?: Size(1280, 720)
    }
    
    private fun getCameraId(cameraManager: CameraManager, useFrontCamera: Boolean): String? {
        val facing = if (useFrontCamera) {
            CameraCharacteristics.LENS_FACING_FRONT
        } else {
            CameraCharacteristics.LENS_FACING_BACK
        }
        
        try {
            for (cameraId in cameraManager.cameraIdList) {
                val characteristics = cameraManager.getCameraCharacteristics(cameraId)
                if (characteristics.get(CameraCharacteristics.LENS_FACING) == facing) {
                    return cameraId
                }
            }
            
            // Fallback to any available camera
            return cameraManager.cameraIdList.firstOrNull()
        } catch (e: Exception) {
            Log.e(TAG, "Error getting camera ID: ${e.message}", e)
            return null
        }
    }
    
    private fun createCaptureSession() {
        try {
            val surface = imageReader?.surface
            if (surface == null) {
                Log.e(TAG, "ImageReader surface is null")
                finishWithResult(null)
                return
            }
            
            Log.d(TAG, "Creating capture session")
            
            cameraDevice?.createCaptureSession(
                listOf(surface),
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(session: CameraCaptureSession) {
                        Log.d(TAG, "Capture session configured")
                        captureSession = session
                        
                        // Small delay to let camera settle
                        backgroundHandler?.postDelayed({
                            captureStillPicture()
                        }, 300)
                    }
                    
                    override fun onConfigureFailed(session: CameraCaptureSession) {
                        Log.e(TAG, "Capture session configuration failed")
                        finishWithResult(null)
                    }
                },
                backgroundHandler
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error creating capture session: ${e.message}", e)
            finishWithResult(null)
        }
    }
    
    private fun captureStillPicture() {
        Log.d(TAG, "Capturing still picture")
        
        try {
            val device = cameraDevice
            val session = captureSession
            val reader = imageReader
            
            if (device == null || session == null || reader == null) {
                Log.e(TAG, "Camera resources not ready")
                finishWithResult(null)
                return
            }
            
            val captureBuilder = device.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
            captureBuilder.addTarget(reader.surface)
            
            // Auto settings
            captureBuilder.set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
            captureBuilder.set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON_AUTO_FLASH)
            captureBuilder.set(CaptureRequest.JPEG_ORIENTATION, 0)
            
            session.capture(
                captureBuilder.build(),
                object : CameraCaptureSession.CaptureCallback() {
                    override fun onCaptureCompleted(
                        session: CameraCaptureSession,
                        request: CaptureRequest,
                        result: TotalCaptureResult
                    ) {
                        Log.d(TAG, "Capture completed")
                        // Image will be handled by ImageReader listener
                    }
                    
                    override fun onCaptureFailed(
                        session: CameraCaptureSession,
                        request: CaptureRequest,
                        failure: CaptureFailure
                    ) {
                        Log.e(TAG, "Capture failed: ${failure.reason}")
                        finishWithResult(null)
                    }
                },
                backgroundHandler
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error capturing image: ${e.message}", e)
            finishWithResult(null)
        }
    }
    
    private fun saveImage(image: Image): String? {
        return try {
            val buffer = image.planes[0].buffer
            val bytes = ByteArray(buffer.remaining())
            buffer.get(bytes)
            
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "camera_$timestamp.jpg"
            val file = File(context.cacheDir, fileName)
            
            FileOutputStream(file).use { output ->
                output.write(bytes)
                output.flush()
            }
            
            Log.d(TAG, "Image saved to: ${file.absolutePath}, size: ${file.length()} bytes")
            file.absolutePath
        } catch (e: Exception) {
            Log.e(TAG, "Error saving image: ${e.message}", e)
            null
        }
    }
    
    private fun finishWithResult(result: String?) {
        Log.d(TAG, "finishWithResult: $result")
        
        // Post to main thread
        Handler(Looper.getMainLooper()).post {
            pendingCallback?.invoke(result)
            pendingCallback = null
        }
        
        // Cleanup
        closeCameraResources()
    }
    
    private fun startBackgroundThread() {
        if (backgroundThread == null) {
            backgroundThread = HandlerThread("CameraBackground")
            backgroundThread?.start()
            backgroundHandler = Handler(backgroundThread!!.looper)
        }
    }
    
    private fun stopBackgroundThread() {
        backgroundThread?.quitSafely()
        try {
            backgroundThread?.join()
            backgroundThread = null
            backgroundHandler = null
        } catch (e: InterruptedException) {
            Log.e(TAG, "Error stopping background thread: ${e.message}", e)
        }
    }
    
    private fun closeCameraResources() {
        Log.d(TAG, "closeCameraResources called")
        try {
            cameraOpenCloseLock.acquire()
            
            captureSession?.close()
            captureSession = null
            
            cameraDevice?.close()
            cameraDevice = null
            
            imageReader?.close()
            imageReader = null
            
        } catch (e: Exception) {
            Log.e(TAG, "Error closing camera: ${e.message}", e)
        } finally {
            cameraOpenCloseLock.release()
        }
        
        stopBackgroundThread()
    }
    
    fun release() {
        Log.d(TAG, "release called")
        closeCameraResources()
    }
}
