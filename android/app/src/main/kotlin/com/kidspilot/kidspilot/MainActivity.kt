package com.kidspilot.kidspilot

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import android.util.Log
import kotlinx.coroutines.*
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    
    private val CHANNEL = "com.kidspilot/screen_mirror"
    private val SCREEN_STREAM_CHANNEL = "com.kidspilot/screen_stream"
    private val SCREEN_CAPTURE_REQUEST_CODE = 1001
    
    private var methodChannel: MethodChannel? = null
    private var streamChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    
    private val coroutineScope = CoroutineScope(Dispatchers.Main + Job())
    private var screenCaptureJob: Job? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAccessibilityServiceEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    openAccessibilitySettings()
                    result.success(null)
                }
                "requestScreenCapturePermission" -> {
                    requestScreenCapturePermission()
                    result.success(null)
                }
                "startScreenCapture" -> {
                    startScreenCaptureStream()
                    result.success(true)
                }
                "stopScreenCapture" -> {
                    stopScreenCaptureStream()
                    result.success(null)
                }
                "sendTouchEvent" -> {
                    val x = call.argument<Double>("x")?.toFloat() ?: 0f
                    val y = call.argument<Double>("y")?.toFloat() ?: 0f
                    sendTouchEvent(x, y)
                    result.success(null)
                }
                "sendSwipeGesture" -> {
                    val startX = call.argument<Double>("startX")?.toFloat() ?: 0f
                    val startY = call.argument<Double>("startY")?.toFloat() ?: 0f
                    val endX = call.argument<Double>("endX")?.toFloat() ?: 0f
                    val endY = call.argument<Double>("endY")?.toFloat() ?: 0f
                    val duration = call.argument<Int>("duration")?.toLong() ?: 300L
                    sendSwipeGesture(startX, startY, endX, endY, duration)
                    result.success(null)
                }
                "pressHome" -> {
                    pressHome()
                    result.success(null)
                }
                "pressBack" -> {
                    pressBack()
                    result.success(null)
                }
                "pressRecents" -> {
                    pressRecents()
                    result.success(null)
                }
                "volumeUp" -> {
                    volumeUp()
                    result.success(null)
                }
                "volumeDown" -> {
                    volumeDown()
                    result.success(null)
                }
                "toggleScreen" -> {
                    toggleScreen()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        streamChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_STREAM_CHANNEL)
        streamChannel?.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }
            
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }
    
    private fun isAccessibilityServiceEnabled(): Boolean {
        val service = "${packageName}/${RemoteControlService::class.java.canonicalName}"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        )
        return enabledServices?.contains(service) == true
    }
    
    private fun openAccessibilitySettings() {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }
    
    private fun requestScreenCapturePermission() {
        val mediaProjectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        startActivityForResult(
            mediaProjectionManager.createScreenCaptureIntent(),
            SCREEN_CAPTURE_REQUEST_CODE
        )
    }
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        if (requestCode == SCREEN_CAPTURE_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                val mediaProjectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                val mediaProjection = mediaProjectionManager.getMediaProjection(resultCode, data)
                
                if (mediaProjection != null) {
                    val metrics = resources.displayMetrics
                    RemoteControlService.instance?.startScreenCapture(
                        mediaProjection,
                        metrics.widthPixels,
                        metrics.heightPixels
                    )
                }
            }
        }
    }
    
    private fun startScreenCaptureStream() {
        screenCaptureJob?.cancel()
        screenCaptureJob = coroutineScope.launch(Dispatchers.IO) {
            while (isActive) {
                try {
                    val bitmap = RemoteControlService.instance?.captureScreen()
                    if (bitmap != null) {
                        val bytes = RemoteControlService.instance?.bitmapToBytes(bitmap, 60)
                        if (bytes != null) {
                            withContext(Dispatchers.Main) {
                                eventSink?.success(bytes)
                            }
                        }
                        bitmap.recycle()
                    }
                    delay(100) // 10 FPS
                } catch (e: Exception) {
                    Log.e("ScreenCapture", "Error capturing screen", e)
                }
            }
        }
    }
    
    private fun stopScreenCaptureStream() {
        screenCaptureJob?.cancel()
        screenCaptureJob = null
    }
    
    private fun sendTouchEvent(x: Float, y: Float) {
        RemoteControlService.instance?.performTouch(x, y)
    }
    
    private fun sendSwipeGesture(startX: Float, startY: Float, endX: Float, endY: Float, duration: Long) {
        RemoteControlService.instance?.performSwipe(startX, startY, endX, endY, duration)
    }
    
    private fun pressHome() {
        RemoteControlService.instance?.performHome()
    }
    
    private fun pressBack() {
        RemoteControlService.instance?.performBack()
    }
    
    private fun pressRecents() {
        RemoteControlService.instance?.performRecents()
    }
    
    private fun volumeUp() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioManager.adjustStreamVolume(
            AudioManager.STREAM_MUSIC,
            AudioManager.ADJUST_RAISE,
            AudioManager.FLAG_SHOW_UI
        )
    }
    
    private fun volumeDown() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioManager.adjustStreamVolume(
            AudioManager.STREAM_MUSIC,
            AudioManager.ADJUST_LOWER,
            AudioManager.FLAG_SHOW_UI
        )
    }
    
    private fun toggleScreen() {
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT_WATCH) {
            if (powerManager.isInteractive) {
                // 화면 끄기는 시스템 권한 필요 - 대신 키 이벤트 전송
                val keyEvent = KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_POWER)
                dispatchKeyEvent(keyEvent)
            }
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        coroutineScope.cancel()
    }
}
