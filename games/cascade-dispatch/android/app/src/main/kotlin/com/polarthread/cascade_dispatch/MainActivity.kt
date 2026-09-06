package com.polarthread.cascade_dispatch

import android.media.AudioAttributes
import android.media.SoundPool
import android.view.HapticFeedbackConstants
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sounds: SoundPool? = null
    private val readySounds = mutableSetOf<Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("dispatch_local_v1", MODE_PRIVATE)
        val pool = runCatching { SoundPool.Builder().setMaxStreams(3).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        ).build() }.getOrNull()
        sounds = pool
        pool?.setOnLoadCompleteListener { _, id, status ->
            if (status == 0) readySounds.add(id)
        }
        val ids = if (pool == null) emptyMap<String, Int>() else runCatching { mapOf(
            "hold" to pool.load(this, R.raw.dispatch_hold, 1),
            "deliver" to pool.load(this, R.raw.dispatch_deliver, 1),
            "clear" to pool.load(this, R.raw.dispatch_clear, 1),
            "jam" to pool.load(this, R.raw.dispatch_jam, 1),
            "blocked" to pool.load(this, R.raw.dispatch_blocked, 1),
            "undo" to pool.load(this, R.raw.dispatch_undo, 1)
        ) }.getOrDefault(emptyMap())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/cascade_dispatch").setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> result.success(preferences.getString("session", null))
                "write" -> {
                    val value = call.arguments as? String
                    if (value == null || value.length > 8192) {
                        result.error("invalid_save", "Invalid local save", null)
                    } else if (preferences.edit().putString("session", value).commit()) {
                        result.success(null)
                    } else {
                        result.error("save_failed", "Local save failed", null)
                    }
                }
                "feedback" -> {
                    val event = call.argument<String>("event")
                    if (call.argument<Boolean>("sound") == true) {
                        val id = ids[event]
                        if (id != null && readySounds.contains(id)) {
                            runCatching { pool?.play(id, 0.65f, 0.65f, 1, 0, 1f) }
                        }
                    }
                    if (call.argument<Boolean>("haptics") == true) {
                        val effect = when (event) {
                            "clear" -> HapticFeedbackConstants.CONFIRM
                            "jam", "blocked" -> HapticFeedbackConstants.REJECT
                            else -> HapticFeedbackConstants.CLOCK_TICK
                        }
                        // View feedback honours the device preference and needs no permission.
                        runCatching { window.decorView.performHapticFeedback(effect) }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onPause() {
        sounds?.autoPause()
        super.onPause()
    }

    override fun onDestroy() {
        sounds?.release()
        sounds = null
        readySounds.clear()
        super.onDestroy()
    }
}
