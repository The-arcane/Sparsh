package com.sparsh.pocket_pilot_nav

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * PocketPilot Nav — Standalone 2nd Android Demo App.
 * Notice: ZERO Vibrator imports, ZERO vibration code!
 * Delegates 100% of tactile output to Sparsh HapticLang via com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC.
 */
class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL = "com.sparsh.pocketpilot/sdk"
        const val TELEMETRY_CHANNEL = "com.sparsh.pocketpilot/telemetry"
        const val ACTION_PLAY_SEMANTIC = "com.sparsh.hapticlang.ACTION_PLAY_SEMANTIC"
        const val ACTION_PLAYED = "com.sparsh.hapticlang.ACTION_PLAYED"
        const val SPARSH_PKG = "com.sparsh.sparsh"
    }

    private var telemetrySink: EventChannel.EventSink? = null
    private val playedReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != ACTION_PLAYED) return
            telemetrySink?.success(
                mapOf(
                    "tier" to (intent.getStringExtra("tier") ?: "unknown"),
                    "totalMs" to intent.getIntExtra("totalMs", 0),
                    "played" to intent.getBooleanExtra("played", false),
                    "summary" to (intent.getStringExtra("summary") ?: "")
                )
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "sendHapticLang") {
                    val args = call.arguments as? Map<*, *>
                    val json = args?.get("extra_json") as? String
                    val env = (args?.get("env") as? String) ?: "quiet"
                    val intent = Intent(ACTION_PLAY_SEMANTIC).apply {
                        setPackage(SPARSH_PKG)
                        putExtra("caller_app", "PocketPilot Nav")
                        putExtra("env", env)
                        if (json != null) putExtra("extra_json", json)
                    }
                    sendBroadcast(intent)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, TELEMETRY_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    telemetrySink = events
                    val filter = IntentFilter(ACTION_PLAYED)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        registerReceiver(playedReceiver, filter, Context.RECEIVER_EXPORTED)
                    } else {
                        @Suppress("UnspecifiedRegisterReceiverFlag")
                        registerReceiver(playedReceiver, filter)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    telemetrySink = null
                    try {
                        unregisterReceiver(playedReceiver)
                    } catch (_: Throwable) {}
                }
            })
    }
}
