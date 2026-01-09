package com.updaterx.updaterx

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import java.io.File
import java.text.SimpleDateFormat
import java.util.*

class AudioRecorderHelper(private val context: Context) {
    
    private val TAG = "AudioRecorderHelper"
    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false
    private var outputFile: File? = null
    private val handler = Handler(Looper.getMainLooper())
    
    fun hasPermission(): Boolean {
        val hasPermission = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        Log.d(TAG, "hasPermission: $hasPermission")
        return hasPermission
    }
    
    fun startRecording(durationSeconds: Int, callback: (String?) -> Unit) {
        Log.d(TAG, "startRecording called with duration: $durationSeconds seconds")
        
        if (isRecording) {
            Log.e(TAG, "Already recording, returning null")
            callback(null)
            return
        }
        
        if (!hasPermission()) {
            Log.e(TAG, "No RECORD_AUDIO permission, returning null")
            callback(null)
            return
        }
        
        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "audio_$timestamp.m4a"
            
            // Use cache directory for better compatibility
            val cacheDir = context.cacheDir
            outputFile = File(cacheDir, fileName)
            
            Log.d(TAG, "Output file: ${outputFile?.absolutePath}")
            
            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(context)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            
            mediaRecorder?.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setAudioEncodingBitRate(128000)
                setAudioSamplingRate(44100)
                setOutputFile(outputFile?.absolutePath)
                prepare()
                start()
            }
            
            isRecording = true
            Log.d(TAG, "Recording started successfully")
            
            // Stop recording after duration
            handler.postDelayed({
                Log.d(TAG, "Duration elapsed, stopping recording")
                stopRecording(callback)
            }, (durationSeconds * 1000).toLong())
            
        } catch (e: Exception) {
            Log.e(TAG, "Error starting recording: ${e.message}", e)
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun stopRecording(callback: (String?) -> Unit) {
        Log.d(TAG, "stopRecording called, isRecording: $isRecording")
        
        if (!isRecording) {
            Log.e(TAG, "Not recording, returning null")
            callback(null)
            return
        }
        
        try {
            mediaRecorder?.stop()
            mediaRecorder?.reset()
            mediaRecorder?.release()
            
            val filePath = outputFile?.absolutePath
            Log.d(TAG, "Recording stopped, file path: $filePath")
            
            // Verify file exists and has content
            val file = outputFile
            if (file != null && file.exists()) {
                Log.d(TAG, "File exists, size: ${file.length()} bytes")
                if (file.length() > 0) {
                    cleanupRecording()
                    callback(filePath)
                    return
                } else {
                    Log.e(TAG, "File is empty!")
                }
            } else {
                Log.e(TAG, "File does not exist!")
            }
            
            cleanupRecording()
            callback(null)
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping recording: ${e.message}", e)
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun cleanupRecording() {
        Log.d(TAG, "cleanupRecording called")
        isRecording = false
        mediaRecorder?.release()
        mediaRecorder = null
        outputFile = null
    }
    
    fun release() {
        Log.d(TAG, "release called")
        if (isRecording) {
            try {
                mediaRecorder?.stop()
            } catch (e: Exception) {
                Log.e(TAG, "Error in release: ${e.message}")
            }
        }
        cleanupRecording()
    }
}
