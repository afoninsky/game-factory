package com.polarthread.vault_expedition

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private var sounds: Map<String, Int> = emptyMap()
    private val loaded = mutableSetOf<Int>()
    private var baseStream = 0
    private var dangerStream = 0
    private var musicEnabled = false
    private var suspended = false
    private var intensity = 0f
    private val handler = Handler(Looper.getMainLooper())
    private val activeEffects = mutableSetOf<Int>()
    private val maxEffects = 6
    private var duckUntil = 0L

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        val soundPool = SoundPool.Builder().setMaxStreams(8)
            .setAudioAttributes(attributes).build()
        pool = soundPool
        soundPool.setOnLoadCompleteListener { _, id, status ->
            if (status == 0) {
                loaded.add(id)
                if (!suspended) startMusicIfReady()
            }
        }
        sounds = mapOf(
            "step" to soundPool.load(this, R.raw.knell_step, 1),
            "strike" to soundPool.load(this, R.raw.knell_strike, 1),
            "pulse" to soundPool.load(this, R.raw.knell_pulse, 1),
            "hurt" to soundPool.load(this, R.raw.knell_hurt, 1),
            "heal" to soundPool.load(this, R.raw.knell_heal, 1),
            "pickup" to soundPool.load(this, R.raw.knell_pickup, 1),
            "seal" to soundPool.load(this, R.raw.knell_seal, 1),
            "upgrade" to soundPool.load(this, R.raw.knell_upgrade, 1),
            "win" to soundPool.load(this, R.raw.knell_win, 1),
            "loss" to soundPool.load(this, R.raw.knell_loss, 1),
            "ui" to soundPool.load(this, R.raw.knell_ui, 1),
            "music_base" to soundPool.load(this, R.raw.knell_music_base, 1),
            "music_danger" to soundPool.load(this, R.raw.knell_music_danger, 1),
        )
        MethodChannel(engine.dartExecutor.binaryMessenger, "games_factory/knellburrow")
            .setMethodCallHandler(::handleCall)
    }

    private fun handleCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "load" -> result.success(getPreferences(Context.MODE_PRIVATE).getString("appSave", null))
                "save" -> {
                    val data = call.arguments as? String
                    result.success(data != null && getPreferences(Context.MODE_PRIVATE)
                        .edit().putString("appSave", data).commit())
                }
                "sound" -> {
                    val cue = call.arguments as? String
                    if (cue == null || cue !in sounds || cue.startsWith("music_")) {
                        result.error("unknown_cue", "Unknown Knellburrow cue", null)
                    } else {
                        val id = sounds.getValue(cue)
                        if (!suspended && id in loaded) {
                            if (activeEffects.size >= maxEffects) {
                                activeEffects.firstOrNull()?.let { pool?.stop(it); activeEffects.remove(it) }
                            }
                            val stream = pool?.play(id, cueVolume(cue), cueVolume(cue), 2, 0, 1f) ?: 0
                            if (stream != 0) {
                                activeEffects.add(stream)
                                handler.postDelayed({ activeEffects.remove(stream) }, 1000L)
                            }
                            if (cue == "hurt" || cue == "pulse") {
                                duckUntil = android.os.SystemClock.uptimeMillis() + 300L
                                applyMusicMix(ducked = true)
                                handler.removeCallbacksAndMessages("duck")
                                handler.postAtTime({ applyMusicMix() }, "duck", duckUntil)
                            }
                        }
                        result.success(null)
                    }
                }
                "music" -> {
                    val args = call.arguments as? Map<*, *>
                    musicEnabled = args?.get("enabled") as? Boolean ?: false
                    intensity = ((args?.get("intensity") as? Number)?.toFloat() ?: 0f).coerceIn(0f, 1f)
                    suspended = false
                    if (musicEnabled) {
                        startMusicIfReady()
                    } else stopMusic()
                    result.success(null)
                }
                "suspend" -> {
                    suspended = true
                    suspendAudio()
                    result.success(null)
                }
                "dispose" -> { stopMusic(); handler.removeCallbacksAndMessages(null); pool?.release(); pool = null; result.success(null) }
                else -> result.notImplemented()
            }
        } catch (error: Exception) {
            result.error("platform_failure", error.message, null)
        }
    }

    private fun startMusicIfReady() {
        val soundPool = pool ?: return
        val base = sounds["music_base"] ?: return
        val danger = sounds["music_danger"] ?: return
        if (!musicEnabled || suspended || base !in loaded || danger !in loaded) return
        if (baseStream == 0) baseStream = soundPool.play(base, .18f, .18f, 0, -1, 1f)
        if (dangerStream == 0) dangerStream = soundPool.play(danger, 0f, 0f, 0, -1, 1f)
        applyMusicMix()
    }

    private fun stopMusic() {
        pool?.let { soundPool ->
            if (baseStream != 0) soundPool.stop(baseStream)
            if (dangerStream != 0) soundPool.stop(dangerStream)
        }
        baseStream = 0
        dangerStream = 0
        duckUntil = 0L
    }

    private fun suspendAudio() {
        pool?.autoPause()
        activeEffects.forEach { pool?.stop(it) }
        activeEffects.clear()
        stopMusic()
    }

    private fun applyMusicMix(ducked: Boolean = false) {
        val soundPool = pool ?: return
        if (ducked) duckUntil = android.os.SystemClock.uptimeMillis() + 300L
        val factor = if (android.os.SystemClock.uptimeMillis() < duckUntil) .35f else 1f
        if (baseStream != 0) soundPool.setVolume(baseStream, .18f * factor, .18f * factor)
        if (dangerStream != 0) {
            val volume = .10f * intensity * factor
            soundPool.setVolume(dangerStream, volume, volume)
        }
    }

    private fun cueVolume(cue: String): Float = if (cue == "step") .25f else .56f

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        stopMusic()
        pool?.release()
        pool = null
        super.onDestroy()
    }

    override fun onPause() {
        suspended = true
        suspendAudio()
        super.onPause()
    }
}
