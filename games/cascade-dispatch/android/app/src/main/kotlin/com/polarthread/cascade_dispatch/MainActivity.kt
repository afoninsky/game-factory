package com.polarthread.cascade_dispatch

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import android.view.HapticFeedbackConstants
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.pow
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private var sounds: SoundPool? = null
    private var musicPlayer: MediaPlayer? = null
    private val readySounds = mutableSetOf<Int>()
    private val ids = mutableMapOf<String, Int>()
    private val handler = Handler(Looper.getMainLooper())
    private var foreground = true
    private var audioActive = false
    private var musicEnabled = true
    private var soundEnabled = true
    private var lastSoundAt = 0L
    private var musicPrepared = false
    private var duckGeneration = 0
    private fun gain(db: Double) = 10.0.pow(db / 20.0).toFloat()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("dispatch_local_v1", MODE_PRIVATE)
        val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        sounds = runCatching { SoundPool.Builder().setMaxStreams(4)
            .setAudioAttributes(attributes).build() }.getOrNull()
        sounds?.setOnLoadCompleteListener { _, id, status -> if (status == 0) readySounds.add(id) }
        // Flutter's asset directory is bundled locally; WAVs remain uncompressed for descriptors.
        for (name in listOf("tap", "hold", "deliver", "cascade", "clear", "jam", "blocked", "undo", "start")) {
            runCatching {
                assets.openFd("flutter_assets/assets/audio/$name.wav").use { file ->
                    sounds?.load(file, 1)?.let { ids[name] = it }
                }
            }
        }
        runCatching {
            val player = MediaPlayer()
            musicPlayer = player
            player.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            assets.openFd("flutter_assets/assets/audio/music.wav").use { file ->
                player.setDataSource(file.fileDescriptor, file.startOffset, file.length)
            }
            player.isLooping = true
            player.setVolume(gain(-19.0), gain(-19.0))
            player.setOnPreparedListener { musicPrepared = true; updateMusic() }
            player.setOnErrorListener { _, _, _ -> musicPrepared = false; true }
            player.prepareAsync()
        }.onFailure { runCatching { musicPlayer?.release() }; musicPlayer = null }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/cascade_dispatch").setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> result.success(preferences.getString("session", null))
                "write" -> {
                    val value = call.arguments as? String
                    if (value == null || value.length > 8192) result.error("invalid_save", "Invalid local save", null)
                    else if (preferences.edit().putString("session", value).commit()) result.success(null)
                    else result.error("save_failed", "Local save failed", null)
                }
                "configureAudio" -> {
                    audioActive = call.argument<Boolean>("active") == true
                    musicEnabled = call.argument<Boolean>("music") == true
                    soundEnabled = call.argument<Boolean>("sound") == true
                    if (!audioActive || !soundEnabled) runCatching { sounds?.autoPause() }
                    updateMusic(); result.success(null)
                }
                "feedback" -> {
                    val event = call.argument<String>("event") ?: "tap"
                    if (foreground && audioActive) {
                        val now = android.os.SystemClock.uptimeMillis()
                        if (soundEnabled && call.argument<Boolean>("sound") == true && now-lastSoundAt >= 45) {
                            lastSoundAt = now
                            val id = ids[event]
                            if (id != null && readySounds.contains(id)) {
                                val pitch = if (event in listOf("clear", "cascade", "start")) 1f else .98f + Random.nextFloat()*.04f
                                runCatching { sounds?.play(id, gain(-5.0), gain(-5.0), 1, 0, pitch) }
                                val generation = ++duckGeneration
                                runCatching { musicPlayer?.setVolume(gain(-26.0), gain(-26.0)) }
                                handler.postDelayed({ if (generation == duckGeneration && foreground && audioActive)
                                    { runCatching { musicPlayer?.setVolume(gain(-19.0), gain(-19.0)) }; updateMusic() } }, 650)
                            }
                        }
                        if (call.argument<Boolean>("haptics") == true) {
                            val effect = when (event) {
                                "clear", "cascade" -> HapticFeedbackConstants.CONFIRM
                                "jam", "blocked" -> HapticFeedbackConstants.REJECT
                                else -> HapticFeedbackConstants.CLOCK_TICK
                            }
                            runCatching { window.decorView.performHapticFeedback(effect) }
                        }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun updateMusic() {
        if (!musicPrepared) return
        runCatching {
            val player = musicPlayer ?: return
            if (foreground && audioActive && musicEnabled) {
                // Preserve audio the owner is already listening to in another app.
                val manager = getSystemService(AUDIO_SERVICE) as AudioManager
                if (!player.isPlaying && !manager.isMusicActive) {
                    player.setVolume(gain(-19.0), gain(-19.0)); player.start()
                }
            } else if (player.isPlaying) player.pause()
        }
    }
    override fun onResume() { super.onResume(); foreground = true; updateMusic() }
    override fun onPause() {
        foreground = false; duckGeneration++
        runCatching { sounds?.autoPause() }; updateMusic()
        super.onPause()
    }
    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        runCatching { sounds?.release() }; runCatching { musicPlayer?.release() }
        sounds = null; musicPlayer = null; readySounds.clear()
        super.onDestroy()
    }
}
