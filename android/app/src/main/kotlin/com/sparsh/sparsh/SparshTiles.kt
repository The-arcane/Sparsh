package com.sparsh.sparsh

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import org.json.JSONObject
import java.io.File
import java.util.Calendar

/**
 * Quick Settings Tile 1: Feel Current Time (zero extra permissions, works from lock screen shade).
 * Vibrates hours (long pulses = 5h, short = 1h) + pause + tens of minutes.
 */
class FeelTimeTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Feel Time"
            updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val cal = Calendar.getInstance()
        var hour = cal.get(Calendar.HOUR)
        if (hour == 0) hour = 12
        val minTens = cal.get(Calendar.MINUTE) / 10
        val segs = mutableListOf<Map<String, Any>>()
        var cursor = 0
        val fives = hour / 5
        val ones = hour % 5
        repeat(fives) {
            segs.add(mapOf("startMs" to cursor, "durationMs" to 210, "amplitude" to 235))
            cursor += 320
        }
        repeat(ones) {
            segs.add(mapOf("startMs" to cursor, "durationMs" to 70, "amplitude" to 200))
            cursor += 170
        }
        cursor += 280
        repeat(minTens) {
            segs.add(mapOf("startMs" to cursor, "durationMs" to 65, "amplitude" to 170))
            cursor += 165
        }
        HapticEngine(applicationContext).playPattern(
            mapOf("tier" to "rich", "usage" to "alarm", "segments" to segs)
        )
    }
}

/**
 * Quick Settings Tile 2: Feel Real Battery Level (1 pulse per 20% charge).
 */
class FeelBatteryTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Feel Battery"
            updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val engine = HapticEngine(applicationContext)
        val pct = engine.getBatteryPercent().coerceIn(0, 100)
        val bars = ((pct + 19) / 20).coerceIn(1, 5)
        val segs = mutableListOf<Map<String, Any>>()
        var cursor = 0
        repeat(bars) {
            segs.add(mapOf("startMs" to cursor, "durationMs" to 90, "amplitude" to 220))
            cursor += 210
        }
        engine.playPattern(mapOf("tier" to "rich", "usage" to "alarm", "segments" to segs))
    }
}

/**
 * Quick Settings Tile 3: Toggle Sparsh Quiet Mode (only Important alerts buzz).
 */
class QuietModeTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }

    override fun onClick() {
        super.onClick()
        val file = File(filesDir, RelayListenerService.CONFIG_FILE)
        val json = try {
            if (file.exists()) JSONObject(file.readText()) else JSONObject()
        } catch (_: Throwable) {
            JSONObject()
        }
        val next = !json.optBoolean("quietEnabled", false)
        json.put("quietEnabled", next)
        try {
            file.writeText(json.toString())
        } catch (_: Throwable) {}
        refreshTile()
        HapticEngine(applicationContext).playPattern(
            mapOf(
                "tier" to "rich",
                "usage" to "notification",
                "segments" to listOf(
                    mapOf("startMs" to 0, "durationMs" to if (next) 180 else 70, "amplitude" to 190)
                )
            )
        )
    }

    private fun refreshTile() {
        val file = File(filesDir, RelayListenerService.CONFIG_FILE)
        val isQuiet = try {
            if (file.exists()) JSONObject(file.readText()).optBoolean("quietEnabled", false) else false
        } catch (_: Throwable) {
            false
        }
        qsTile?.apply {
            state = if (isQuiet) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
            label = if (isQuiet) "Sparsh Quiet" else "Sparsh Active"
            updateTile()
        }
    }
}

/**
 * Quick Settings Tile 4: Launch Sparsh straight into full-screen Eyes-Free Pocket Mode.
 */
class PocketModeTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Pocket Mode"
            updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("sparsh_launch_target", "pocket")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pi = PendingIntent.getActivity(
                this,
                4202,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
