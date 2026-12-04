package com.sparsh.sparsh

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        const val HAPTIC_CHANNEL = "com.sparsh.app/haptics"
        const val RELAY_CHANNEL = "com.sparsh.app/relay"
        const val HEADING_EVENT_CHANNEL = "com.sparsh.app/heading"
        const val CONTEXT_EVENT_CHANNEL = "com.sparsh.app/context"
        const val TEST_CHANNEL_ID = "sparsh_relay_test"
    }

    private lateinit var hapticEngine: HapticEngine

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        hapticEngine = HapticEngine(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HAPTIC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCapabilities" -> result.success(hapticEngine.getCapabilities())
                    "playPattern" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args == null) {
                            result.error("INVALID_ARGS", "Expected pattern map", null)
                        } else {
                            result.success(hapticEngine.playPattern(args))
                        }
                    }
                    "cancel" -> {
                        hapticEngine.cancel()
                        result.success(true)
                    }
                    "scheduleDelayedTest" -> {
                        val args = call.arguments as? Map<*, *>
                        val delayMs = (args?.get("delayMs") as? Number)?.toLong() ?: 4000L
                        val pattern = args?.get("pattern") as? Map<*, *>
                        if (pattern == null) {
                            result.error("INVALID_ARGS", "Expected pattern map", null)
                        } else {
                            hapticEngine.scheduleDelayedTest(delayMs, pattern)
                            result.success(true)
                        }
                    }
                    "getBatteryPercent" -> result.success(hapticEngine.getBatteryPercent())
                    "runHapticEchoCheck" -> {
                        hapticEngine.runHapticEchoCheck { echoMap ->
                            result.success(echoMap)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RELAY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isListenerEnabled" -> {
                        val flat = Settings.Secure.getString(
                            contentResolver,
                            "enabled_notification_listeners"
                        ) ?: ""
                        result.success(flat.contains(packageName))
                    }
                    "isListenerConnected" -> {
                        result.success(RelayListenerService.isConnected)
                    }
                    "openListenerSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "openBatterySettings" -> {
                        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "syncRelayData" -> {
                        val args = call.arguments as? Map<*, *>
                        val patternsJson = args?.get("patternsJson") as? String
                        val configJson = args?.get("configJson") as? String
                        if (patternsJson != null) {
                            File(filesDir, RelayListenerService.PATTERNS_FILE).writeText(patternsJson)
                        }
                        if (configJson != null) {
                            File(filesDir, RelayListenerService.CONFIG_FILE).writeText(configJson)
                        }
                        result.success(true)
                    }
                    "getNativeEvents" -> {
                        val file = File(filesDir, RelayListenerService.EVENTS_FILE)
                        val lines = if (file.exists()) {
                            file.readLines().filter { it.isNotBlank() }.reversed()
                        } else {
                            emptyList()
                        }
                        result.success(lines)
                    }
                    "clearNativeEvents" -> {
                        val file = File(filesDir, RelayListenerService.EVENTS_FILE)
                        if (file.exists()) file.delete()
                        result.success(true)
                    }
                    "triggerTestNotification" -> {
                        val args = call.arguments as? Map<*, *>
                        val title = (args?.get("title") as? String) ?: "Sparsh Demo"
                        postTestNotification(title)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, HEADING_EVENT_CHANNEL)
            .setStreamHandler(HeadingStreamHandler(applicationContext))

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CONTEXT_EVENT_CHANNEL)
            .setStreamHandler(ContextStreamHandler(applicationContext))
    }

    private fun postTestNotification(title: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                TEST_CHANNEL_ID,
                "Sparsh Relay Test",
                NotificationManager.IMPORTANCE_DEFAULT
            )
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, TEST_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notif = builder
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText("HapticLang Relay test notification")
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .build()
        nm.notify("sparsh_relay_test", 1001, notif)
    }
}
