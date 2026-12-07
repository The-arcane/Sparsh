package com.sparsh.sparsh

import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.ContactsContract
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
        const val SOUND_SENSE_EVENT_CHANNEL = "com.sparsh.app/sound_sense"
        const val TEST_CHANNEL_ID = "sparsh_relay_test"
        const val REQ_PICK_CONTACT = 4201
        const val REQ_PICK_GGUF = 4202
    }

    private lateinit var hapticEngine: HapticEngine
    private var pendingContactResult: MethodChannel.Result? = null
    private var pendingGgufResult: MethodChannel.Result? = null
    private var launchTarget: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        launchTarget = intent?.getStringExtra("sparsh_launch_target")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        launchTarget = intent.getStringExtra("sparsh_launch_target")
    }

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
                    "runSelfDecodeBenchmark" -> {
                        val pattern = call.arguments as? Map<*, *>
                        if (pattern == null) {
                            result.error("INVALID_ARGS", "Expected pattern map", null)
                        } else {
                            hapticEngine.runSelfDecodeBenchmark(pattern) { benchMap ->
                                result.success(benchMap)
                            }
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
                        val modelJson = args?.get("modelJson") as? String
                        if (patternsJson != null) {
                            File(filesDir, RelayListenerService.PATTERNS_FILE).writeText(patternsJson)
                        }
                        if (configJson != null) {
                            File(filesDir, RelayListenerService.CONFIG_FILE).writeText(configJson)
                        }
                        if (modelJson != null) {
                            File(filesDir, RelayListenerService.MODEL_FILE).writeText(modelJson)
                        }
                        result.success(true)
                    }
                    "pickContact" -> {
                        // Uses Android System Contact Picker — ZERO READ_CONTACTS permission required!
                        pendingContactResult = result
                        val intent = Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI)
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_PICK_CONTACT)
                        } catch (_: Throwable) {
                            pendingContactResult = null
                            result.success(null)
                        }
                    }
                    "pickGgufModel" -> {
                        // Uses Android Storage Access Framework — ZERO storage permission required!
                        pendingGgufResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_PICK_GGUF)
                        } catch (_: Throwable) {
                            pendingGgufResult = null
                            result.success(null)
                        }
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
                    "getSdkEvents" -> {
                        val file = File(filesDir, HapticLangReceiver.SDK_EVENTS_FILE)
                        val lines = if (file.exists()) {
                            file.readLines().filter { it.isNotBlank() }.reversed()
                        } else {
                            emptyList()
                        }
                        result.success(lines)
                    }
                    "sendDemoSdkBroadcast" -> {
                        val args = call.arguments as? Map<*, *>
                        val json = args?.get("extra_json") as? String
                        val caller = (args?.get("caller_app") as? String) ?: "PocketPilot Nav"
                        val env = (args?.get("env") as? String) ?: "quiet"
                        val b = Intent(HapticLangReceiver.ACTION_PLAY_SEMANTIC).apply {
                            setPackage(packageName)
                            putExtra("caller_app", caller)
                            putExtra("env", env)
                            if (json != null) putExtra("extra_json", json)
                        }
                        sendBroadcast(b)
                        result.success(true)
                    }
                    "clearNativeEvents" -> {
                        val file = File(filesDir, RelayListenerService.EVENTS_FILE)
                        if (file.exists()) file.delete()
                        result.success(true)
                    }
                    "triggerTestNotification" -> {
                        val args = call.arguments as? Map<*, *>
                        val title = (args?.get("title") as? String) ?: "Sparsh Demo"
                        val body = (args?.get("body") as? String) ?: "Feel how Sparsh turns alerts into touch"
                        val testPkg = args?.get("testPkg") as? String
                        postTestNotification(title, body, testPkg)
                        result.success(true)
                    }
                    "getReplyContext" -> {
                        val args = call.arguments as? Map<*, *>
                        val alertId = (args?.get("alertId") as? String) ?: ""
                        result.success(
                            if (alertId.isNotEmpty()) RelayListenerService.getReplyContext(alertId) else null
                        )
                    }
                    "replyToAlert" -> {
                        val args = call.arguments as? Map<*, *>
                        val alertId = (args?.get("alertId") as? String) ?: ""
                        val text = (args?.get("text") as? String) ?: ""
                        val ok = if (alertId.isNotEmpty() && text.isNotEmpty()) {
                            RelayListenerService.replyToAlert(applicationContext, alertId, text)
                        } else {
                            false
                        }
                        result.success(ok)
                    }
                    "shareFeeling" -> {
                        val args = call.arguments as? Map<*, *>
                        val text = (args?.get("text") as? String) ?: ""
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        val chooser = Intent.createChooser(sendIntent, "Send Feeling via…")
                        chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        try {
                            startActivity(chooser)
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "startSoundSense" -> {
                        val svc = Intent(this, SoundSenseService::class.java)
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(svc)
                            } else {
                                startService(svc)
                            }
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "stopSoundSense" -> {
                        stopService(Intent(this, SoundSenseService::class.java))
                        result.success(true)
                    }
                    "isSoundSenseRunning" -> {
                        result.success(SoundSenseService.isRunning)
                    }
                    "consumeLaunchTarget" -> {
                        val t = launchTarget
                        launchTarget = null
                        result.success(t)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, HEADING_EVENT_CHANNEL)
            .setStreamHandler(HeadingStreamHandler(applicationContext))

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CONTEXT_EVENT_CHANNEL)
            .setStreamHandler(ContextStreamHandler(applicationContext))

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_SENSE_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    SoundSenseService.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    SoundSenseService.eventSink = null
                }
            })
    }

    @Deprecated("Overrides FlutterActivity result hook for system contact picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_CONTACT) {
            val cb = pendingContactResult
            pendingContactResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                var displayName: String? = null
                try {
                    contentResolver.query(
                        data.data!!,
                        arrayOf(ContactsContract.Contacts.DISPLAY_NAME),
                        null,
                        null,
                        null
                    )?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            displayName = cursor.getString(0)
                        }
                    }
                } catch (_: Throwable) {
                    displayName = null
                }
                cb?.success(displayName)
            } else {
                cb?.success(null)
            }
        } else if (requestCode == REQ_PICK_GGUF) {
            val cb = pendingGgufResult
            pendingGgufResult = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri == null) {
                cb?.success(null)
                return
            }
            Thread {
                try {
                    val mindsDir = File(filesDir, "sparsh_minds")
                    if (!mindsDir.exists()) mindsDir.mkdirs()
                    val dest = File(mindsDir, "imported_offline_mind.gguf")
                    contentResolver.openInputStream(uri)?.use { input ->
                        dest.outputStream().use { output ->
                            input.copyTo(output, bufferSize = 64 * 1024)
                        }
                    }
                    // Verify GGUF 4-byte magic ("GGUF")
                    val magicOk = dest.exists() && dest.length() > 1024 * 1024 && run {
                        val header = ByteArray(4)
                        dest.inputStream().use { it.read(header) == 4 } &&
                            header[0] == 'G'.code.toByte() &&
                            header[1] == 'G'.code.toByte() &&
                            header[2] == 'U'.code.toByte() &&
                            header[3] == 'F'.code.toByte()
                    }
                    if (!magicOk) {
                        dest.delete()
                        runOnUiThread { cb?.success("INVALID_GGUF") }
                    } else {
                        runOnUiThread { cb?.success(dest.absolutePath) }
                    }
                } catch (_: Throwable) {
                    runOnUiThread { cb?.success(null) }
                }
            }.start()
        }
    }

    private fun postTestNotification(title: String, body: String, testPkg: String?) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                TEST_CHANNEL_ID,
                "Sparsh Test Alerts",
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
        val extras = Bundle()
        if (testPkg != null) extras.putString("sparsh_test_pkg", testPkg)

        val notif = builder
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setExtras(extras)
            .setAutoCancel(true)
            .build()
        nm.notify("sparsh_relay_test", (System.currentTimeMillis() % 10000).toInt() + 1000, notif)
    }
}
