package com.polarthread.one_flip_ahead

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private var soundPool: SoundPool? = null
    private var soundIds: Map<String, Int> = emptyMap()
    private val loadedSounds = mutableSetOf<Int>()
    private var musicBaseStream = 0
    private var musicPercussionStream = 0
    private var musicRequested = false
    private var musicIntensity = 0f
    private var musicPaused = false
    private var vibrator: Vibrator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val audioAttributes =
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
        val pool =
            SoundPool.Builder()
                .setMaxStreams(7)
                .setAudioAttributes(audioAttributes)
                .build()
        soundPool = pool
        pool.setOnLoadCompleteListener { _, sampleId, status ->
            if (status == 0) {
                loadedSounds.add(sampleId)
                if (musicRequested) startMusicIfReady()
            }
        }
        soundIds =
            mapOf(
                "music_base" to pool.load(this, R.raw.kitchen_music_base, 1),
                "music_percussion" to pool.load(this, R.raw.kitchen_music_percussion, 1),
                "ui" to pool.load(this, R.raw.kitchen_ui, 1),
                "prep" to pool.load(this, R.raw.kitchen_prep, 1),
                "rotate" to pool.load(this, R.raw.kitchen_rotate, 1),
                "bell" to pool.load(this, R.raw.kitchen_bell, 1),
                "move" to pool.load(this, R.raw.kitchen_move, 1),
                "delivery" to pool.load(this, R.raw.kitchen_delivery, 1),
                "failure" to pool.load(this, R.raw.kitchen_failure, 1),
                "success" to pool.load(this, R.raw.kitchen_success, 1),
            )
        vibrator =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/one_flip_ahead",
        ).setMethodCallHandler(::handleMethod)
    }

    private fun handleMethod(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "loadPreferences" -> result.success(loadPreferences())
            "savePreferences" -> {
                savePreferences(call.arguments as? Map<*, *>)
                result.success(null)
            }
            "recordScore" -> {
                val arguments = call.arguments as? Map<*, *>
                val score = (arguments?.get("score") as? Number)?.toInt()
                val mode =
                    (arguments?.get("mode") as? String)
                        ?.takeIf { it in setOf("arcade", "step") }
                val difficulty =
                    (arguments?.get("difficulty") as? String)
                        ?.takeIf { it in setOf("easy", "normal", "hard") }
                if (score == null || score < 0 || mode == null || difficulty == null) {
                    result.error("invalid_score", "Score scope is invalid", null)
                } else {
                    result.success(recordScore(score, mode, difficulty))
                }
            }
            "startMusic" -> {
                val arguments = call.arguments as? Map<*, *>
                stopMusic()
                musicRequested = arguments?.get("enabled") as? Boolean ?: false
                musicIntensity =
                    ((arguments?.get("intensity") as? Number)?.toFloat() ?: 0f)
                        .coerceIn(0f, 1f)
                musicPaused = false
                if (musicRequested) startMusicIfReady() else stopMusic()
                result.success(null)
            }
            "setMusic" -> {
                val arguments = call.arguments as? Map<*, *>
                musicRequested = arguments?.get("enabled") as? Boolean ?: false
                musicIntensity =
                    ((arguments?.get("intensity") as? Number)?.toFloat() ?: 0f)
                        .coerceIn(0f, 1f)
                musicPaused = false
                if (musicRequested) {
                    soundPool?.autoResume()
                    startMusicIfReady()
                } else {
                    stopMusic()
                }
                result.success(null)
            }
            "pauseMusic" -> {
                musicPaused = true
                soundPool?.autoPause()
                result.success(null)
            }
            "resumeMusic" -> {
                musicPaused = false
                soundPool?.autoResume()
                applyMusicMix()
                result.success(null)
            }
            "stopMusic" -> {
                musicRequested = false
                stopMusic()
                result.success(null)
            }
            "play" -> {
                playFeedback(call.arguments as? Map<*, *>, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun loadPreferences(): Map<String, Any> {
        val preferences = getSharedPreferences("one_flip_ahead", Context.MODE_PRIVATE)
        return mapOf(
            "musicEnabled" to preferences.getBoolean("musicEnabled", true),
            "soundEnabled" to preferences.getBoolean("soundEnabled", true),
            "hapticsEnabled" to preferences.getBoolean("hapticsEnabled", true),
            "difficulty" to preferences.getString("difficulty", "easy")!!,
            "mode" to preferences.getString("mode", "arcade")!!,
        )
    }

    private fun savePreferences(values: Map<*, *>?) {
        if (values == null) return
        getSharedPreferences("one_flip_ahead", Context.MODE_PRIVATE)
            .edit()
            .putBoolean("musicEnabled", values["musicEnabled"] as? Boolean ?: true)
            .putBoolean("soundEnabled", values["soundEnabled"] as? Boolean ?: true)
            .putBoolean("hapticsEnabled", values["hapticsEnabled"] as? Boolean ?: true)
            .putString("difficulty", values["difficulty"] as? String ?: "easy")
            .putString("mode", values["mode"] as? String ?: "arcade")
            .apply()
    }

    private fun recordScore(
        score: Int,
        mode: String,
        difficulty: String,
    ): List<Int> {
        val preferences = getSharedPreferences("one_flip_ahead", Context.MODE_PRIVATE)
        val key = "topScores_${mode}_$difficulty"
        val stored =
            preferences.getString(key, null)
                ?: if (mode == "arcade" && difficulty == "easy") {
                    preferences.getString("topScores", "")
                } else {
                    ""
                }
        val scores =
            (stored
                ?.split(',')
                ?.mapNotNull(String::toIntOrNull)
                ?.filter { it >= 0 }
                .orEmpty() + score)
                .sortedDescending()
                .take(5)
        preferences.edit().putString(key, scores.joinToString(",")).apply()
        return scores
    }

    private fun startMusicIfReady() {
        if (!musicRequested || musicPaused) return
        val pool = soundPool ?: return
        val baseId = soundIds["music_base"] ?: return
        val percussionId = soundIds["music_percussion"] ?: return
        if (baseId !in loadedSounds || percussionId !in loadedSounds) return
        if (musicBaseStream == 0) {
            musicBaseStream = pool.play(baseId, 0.30f, 0.30f, 0, -1, 1f)
        }
        if (musicPercussionStream == 0) {
            musicPercussionStream = pool.play(percussionId, 0f, 0f, 0, -1, 1f)
        }
        applyMusicMix()
    }

    private fun applyMusicMix(ducked: Boolean = false) {
        val pool = soundPool ?: return
        val base = if (ducked) 0.12f else 0.30f
        val percussion = (0.05f + musicIntensity * 0.24f) * if (ducked) 0.35f else 1f
        if (musicBaseStream != 0) pool.setVolume(musicBaseStream, base, base)
        if (musicPercussionStream != 0) {
            pool.setVolume(musicPercussionStream, percussion, percussion)
        }
    }

    private fun stopMusic() {
        val pool = soundPool ?: return
        if (musicBaseStream != 0) pool.stop(musicBaseStream)
        if (musicPercussionStream != 0) pool.stop(musicPercussionStream)
        musicBaseStream = 0
        musicPercussionStream = 0
    }

    private fun playFeedback(
        arguments: Map<*, *>?,
        result: MethodChannel.Result,
    ) {
        val event = arguments?.get("event") as? String
        if (event == null || event !in soundIds || event.startsWith("music_")) {
            result.error("unknown_feedback", "Unknown kitchen feedback event", null)
            return
        }
        val soundEnabled = arguments["soundEnabled"] as? Boolean ?: false
        val hapticsEnabled = arguments["hapticsEnabled"] as? Boolean ?: false
        val variation = (arguments["variation"] as? Number)?.toInt() ?: 0
        if (soundEnabled) {
            val sampleId = soundIds.getValue(event)
            if (sampleId in loadedSounds) {
                val rate =
                    if (event == "prep") {
                        listOf(0.92f, 1.0f, 1.08f, 1.15f)[variation.mod(4)]
                    } else {
                        listOf(0.97f, 1.0f, 1.03f)[variation.mod(3)]
                    }
                soundPool?.play(sampleId, 0.56f, 0.56f, 2, 0, rate)
            }
        }
        if (event == "delivery" || event == "failure" || event == "success") {
            applyMusicMix(ducked = true)
            handler.removeCallbacksAndMessages("music_duck")
            handler.postAtTime({ applyMusicMix() }, "music_duck", android.os.SystemClock.uptimeMillis() + 360)
        }
        if (hapticsEnabled) playHaptic(event)
        result.success(null)
    }

    private fun playHaptic(event: String) {
        val deviceVibrator = vibrator ?: return
        if (!deviceVibrator.hasVibrator()) return
        val durationMs = if (event == "failure" || event == "success") 48L else 18L
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            deviceVibrator.vibrate(durationMs)
            return
        }
        val effect =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val effectId =
                    when (event) {
                        "success" -> VibrationEffect.EFFECT_DOUBLE_CLICK
                        "failure" -> VibrationEffect.EFFECT_HEAVY_CLICK
                        "delivery" -> VibrationEffect.EFFECT_CLICK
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
        handler.removeCallbacksAndMessages(null)
        stopMusic()
        soundPool?.release()
        soundPool = null
        vibrator?.cancel()
        vibrator = null
        super.onDestroy()
    }
}
