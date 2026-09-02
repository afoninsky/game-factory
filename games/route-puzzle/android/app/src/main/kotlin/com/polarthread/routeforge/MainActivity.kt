package com.polarthread.routeforge

import android.content.Context
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var soundPool: SoundPool? = null
    private var soundIds: Map<String, Int> = emptyMap()
    private var vibrator: Vibrator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val attributes =
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        val pool =
            SoundPool.Builder()
                .setMaxStreams(3)
                .setAudioAttributes(attributes)
                .build()
        soundPool = pool
        vibrator =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
        soundIds =
            mapOf(
                "rotate" to pool.load(this, R.raw.route_rotate, 1),
                "placed" to pool.load(this, R.raw.route_placed, 1),
                "solved" to pool.load(this, R.raw.route_solved, 1),
                "rejected" to pool.load(this, R.raw.route_rejected, 1),
                "undo" to pool.load(this, R.raw.route_undo, 1),
            )

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/route_forge_feedback",
        ).setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val arguments = call.arguments as? Map<*, *>
            val event = arguments?.get("event") as? String
            val soundEnabled = arguments?.get("soundEnabled") as? Boolean ?: false
            val hapticsEnabled = arguments?.get("hapticsEnabled") as? Boolean ?: false
            if (event == null || event !in soundIds) {
                result.error("unknown_feedback", "Unknown Route Forge feedback event", null)
                return@setMethodCallHandler
            }
            if (soundEnabled) {
                pool.play(soundIds.getValue(event), 1f, 1f, 1, 0, 1f)
            }
            if (hapticsEnabled) {
                playHaptic(event)
            }
            result.success(null)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/open_url",
        ).setMethodCallHandler { call, result ->
            if (call.method != "open") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val url = call.argument<String>("url")
            if (url == null || !url.startsWith("https://")) {
                result.error("invalid_url", "Only HTTPS URLs can be opened", null)
                return@setMethodCallHandler
            }
            try {
                startActivity(
                    Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        .addCategory(Intent.CATEGORY_BROWSABLE),
                )
                result.success(true)
            } catch (_: ActivityNotFoundException) {
                result.success(false)
            }
        }
    }

    private fun playHaptic(event: String) {
        val deviceVibrator = vibrator ?: return
        if (!deviceVibrator.hasVibrator()) return
        val durationMs = if (event == "solved" || event == "rejected") 45L else 18L
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            deviceVibrator.vibrate(durationMs)
            return
        }
        val effect =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val effectId =
                    when (event) {
                        "solved" -> VibrationEffect.EFFECT_DOUBLE_CLICK
                        "rejected" -> VibrationEffect.EFFECT_HEAVY_CLICK
                        "placed" -> VibrationEffect.EFFECT_CLICK
                        else -> VibrationEffect.EFFECT_TICK
                    }
                VibrationEffect.createPredefined(effectId)
            } else {
                VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
            }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            deviceVibrator.vibrate(
                effect,
                VibrationAttributes.createForUsage(VibrationAttributes.USAGE_MEDIA),
            )
        } else {
            deviceVibrator.vibrate(effect)
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        vibrator?.cancel()
        vibrator = null
        super.onDestroy()
    }
}
