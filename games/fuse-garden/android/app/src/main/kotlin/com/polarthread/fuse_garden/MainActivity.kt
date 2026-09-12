package com.polarthread.fuse_garden

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val soundExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("fuse_garden", MODE_PRIVATE)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.polarthread.fuse_garden/storage",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> result.success(preferences.getString("session_v1", null))
                "write" -> {
                    val value = call.arguments as? String
                    if (value == null) {
                        result.error("invalid_value", "Expected a session string", null)
                    } else {
                        preferences.edit().putString("session_v1", value).apply()
                        result.success(null)
                    }
                }
                "clear" -> {
                    preferences.edit().remove("session_v1").apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.polarthread.fuse_garden/feedback",
        ).setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val cue = call.arguments as? String
            if (cue == null) {
                result.error("invalid_cue", "Expected a sound cue name", null)
                return@setMethodCallHandler
            }
            soundExecutor.execute { playCue(cue) }
            result.success(null)
        }
    }

    override fun onDestroy() {
        soundExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun playCue(cue: String) {
        val notes = when (cue) {
            "start" -> listOf(Note(392.0, 90), Note(523.0, 140))
            "gather" -> listOf(Note(523.0, 70), Note(659.0, 70), Note(784.0, 150))
            "danger" -> listOf(Note(196.0, 110), Note(0.0, 45), Note(196.0, 140))
            "success" -> listOf(Note(523.0, 90), Note(659.0, 90), Note(784.0, 220))
            "loss" -> listOf(Note(330.0, 130), Note(220.0, 220))
            else -> return
        }
        val sampleRate = 22050
        val samples = ShortArray(notes.sumOf { it.milliseconds } * sampleRate / 1000)
        var offset = 0
        for (note in notes) {
            val count = note.milliseconds * sampleRate / 1000
            for (index in 0 until count) {
                if (note.hertz == 0.0) {
                    samples[offset + index] = 0
                    continue
                }
                val position = index.toDouble() / count
                val envelope = when {
                    position < .10 -> position / .10
                    position > .72 -> (1.0 - position) / .28
                    else -> 1.0
                }
                val wave = sin(2.0 * PI * note.hertz * index / sampleRate)
                samples[offset + index] = (wave * envelope * 4200).toInt().toShort()
            }
            offset += count
        }
        var track: AudioTrack? = null
        try {
            val activeTrack = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build(),
                )
                .setBufferSizeInBytes(samples.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()
            track = activeTrack
            activeTrack.write(samples, 0, samples.size, AudioTrack.WRITE_BLOCKING)
            activeTrack.play()
            Thread.sleep(notes.sumOf { it.milliseconds }.toLong() + 30)
        } catch (_: RuntimeException) {
            // Audio is optional feedback; gameplay must remain available.
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        } finally {
            track?.release()
        }
    }

    private data class Note(val hertz: Double, val milliseconds: Int)
}
