package com.updaterx.updaterx

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import java.io.File
import java.text.SimpleDateFormat
import java.util.*

class AudioRecorderHelper(private val context: Context) {
    
    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false
    private var outputFile: File? = null
    private val handler = Handler(Looper.getMainLooper())
    
    fun hasPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }
    
    fun startRecording(durationSeconds: Int, callback: (String?) -> Unit) {
        if (isRecording) {
            callback(null)
            return
        }
        
        if (!hasPermission()) {
            callback(null)
            return
        }
        
        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "audio_$timestamp.m4a"
            outputFile = File(context.getExternalFilesDir(Environment.DIRECTORY_MUSIC), fileName)
            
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
            
            // Stop recording after duration
            handler.postDelayed({
                stopRecording(callback)
            }, (durationSeconds * 1000).toLong())
            
        } catch (e: Exception) {
            e.printStackTrace()
            cleanupRecording()
            callback(null)
        }
    }
    
    private fun stopRecording(callback: (String?) -> Unit) {
        if (!isRecording) {
            callback(null)
            return
        }
        
        try {
            mediaRecorder?.stop()
            mediaRecorder?.reset()
            mediaRecorder?.release()
            
            val filePath = outputFile?.absolutePath
            cleanupRecording()
            callback(filePath)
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
        outputFile = null
    }
    
    fun release() {
        if (isRecording) {
            try {
                mediaRecorder?.stop()
            } catch (e: Exception) {
                // Ignore
            }
        }
        cleanupRecording()
    }
}
