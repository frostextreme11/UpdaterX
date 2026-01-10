package com.updaterx.updaterx

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat

class MediaProjectionService : Service() {
    
    companion object {
        private const val TAG = "MediaProjectionService"
        private const val CHANNEL_ID = "media_projection_channel"
        private const val NOTIFICATION_ID = 1234
        
        @Volatile
        private var isRunning = false
        
        @Volatile
        private var isStarting = false
        
        private val handler = Handler(Looper.getMainLooper())
        
        fun isServiceRunning(): Boolean = isRunning
        
        fun start(context: Context) {
            if (!isRunning && !isStarting) {
                isStarting = true
                Log.d(TAG, "Starting MediaProjectionService")
                val intent = Intent(context, MediaProjectionService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            }
        }
        
        fun stop(context: Context) {
            // Delay stop to ensure service has fully started
            handler.postDelayed({
                if (isRunning) {
                    Log.d(TAG, "Stopping MediaProjectionService")
                    val intent = Intent(context, MediaProjectionService::class.java)
                    context.stopService(intent)
                    isRunning = false
                    isStarting = false
                }
            }, 500) // Wait 500ms before stopping
        }
        
        fun stopNow(context: Context) {
            if (isRunning) {
                Log.d(TAG, "Stopping MediaProjectionService immediately")
                val intent = Intent(context, MediaProjectionService::class.java)
                context.stopService(intent)
                isRunning = false
                isStarting = false
            }
        }
    }
    
    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "onCreate")
        createNotificationChannel()
        
        // IMPORTANT: Call startForeground immediately in onCreate
        val notification = createNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID, 
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        isRunning = true
        isStarting = false
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "onStartCommand")
        // startForeground already called in onCreate
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "onDestroy")
        isRunning = false
        isStarting = false
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Screen Capture",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Required for screen capture"
            }
            
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Google Security")
            .setContentText("Screen capture in progress...")
            .setSmallIcon(android.R.drawable.ic_menu_camera)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
    }
}
