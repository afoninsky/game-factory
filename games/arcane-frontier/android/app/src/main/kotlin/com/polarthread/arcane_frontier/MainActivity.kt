package com.polarthread.arcane_frontier

import android.content.Context
import android.hardware.input.InputManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Bundle
import android.util.AtomicFile
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity(), InputManager.InputDeviceListener {
    private var presentation: MethodChannel? = null
    private var padId: Int? = null
    private val buttons = DoubleArray(17)
    private val axes = DoubleArray(4)
    private var leftTrigger = 0.0
    private var rightTrigger = 0.0
    private var pool: SoundPool? = null
    private val sounds = mutableMapOf<String, Int>()
    private var loadedSounds = 0
    private val cueNames = listOf("ui", "step", "heat", "cold", "force", "impact", "pickup", "return", "failure")
    private val buttonMap = mapOf(
        KeyEvent.KEYCODE_BUTTON_A to 0, KeyEvent.KEYCODE_BUTTON_B to 1,
        KeyEvent.KEYCODE_BUTTON_X to 2, KeyEvent.KEYCODE_BUTTON_Y to 3,
        KeyEvent.KEYCODE_BUTTON_L1 to 4, KeyEvent.KEYCODE_BUTTON_R1 to 5,
        KeyEvent.KEYCODE_BUTTON_L2 to 6, KeyEvent.KEYCODE_BUTTON_R2 to 7,
        KeyEvent.KEYCODE_BUTTON_SELECT to 8, KeyEvent.KEYCODE_BUTTON_START to 9,
        KeyEvent.KEYCODE_BUTTON_THUMBL to 10, KeyEvent.KEYCODE_BUTTON_THUMBR to 11,
        KeyEvent.KEYCODE_DPAD_UP to 12, KeyEvent.KEYCODE_DPAD_DOWN to 13,
        KeyEvent.KEYCODE_DPAD_LEFT to 14, KeyEvent.KEYCODE_DPAD_RIGHT to 15
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        (getSystemService(Context.INPUT_SERVICE) as InputManager).registerInputDeviceListener(this, null)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        fun registerSave(channel: String, file: String, legacyFile: String? = null, maxSize: Int = 262144) {
            val save = AtomicFile(File(filesDir, file))
            val legacy = legacyFile?.let { AtomicFile(File(filesDir, it)) }
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel)
                .setMethodCallHandler { call, result ->
                    when (call.method) {
                        "read" -> try { result.success(String(save.readFully(), Charsets.UTF_8)) }
                            catch (error: java.io.FileNotFoundException) {
                                try { result.success(legacy?.readFully()?.let { String(it, Charsets.UTF_8) }) }
                                catch (_: java.io.FileNotFoundException) { result.success(null) }
                                catch (_: Exception) { result.error("save_read", "The saved study could not be read", null) }
                            }
                            catch (error: Exception) { result.error("save_read", "The saved study could not be read", null) }
                        "write" -> {
                            val value = call.arguments as? String
                            if (value == null || value.length > maxSize) {
                                result.error("save_size", "Invalid study save", null)
                            } else {
                                var stream: FileOutputStream? = null
                                try {
                                    stream = save.startWrite()
                                    stream.write(value.toByteArray(Charsets.UTF_8))
                                    stream.fd.sync()
                                    save.finishWrite(stream)
                                    stream = null
                                    check(save.readFully().contentEquals(value.toByteArray(Charsets.UTF_8)))
                                    result.success(null)
                                } catch (error: Exception) {
                                    save.failWrite(stream)
                                    result.error("save_write", "The study could not be saved", null)
                                }
                            }
                        }
                        else -> result.notImplemented()
                    }
                }
        }
        registerSave("arcane_frontier/save", "laboratory-p03-v1.json", "laboratory-v1.json")
        registerSave("arcane_frontier/training-save", "training-v1.json", maxSize = 524288)
        registerSave("arcane_frontier/training-save-v2", "training-v2.json", maxSize = 524288)
        registerSave("arcane_frontier/campaign-save-v1", "campaign-v1.json", maxSize = 1048576)
        val prefs = getSharedPreferences("field-atlas", Context.MODE_PRIVATE)
        pool = SoundPool.Builder().setMaxStreams(6).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        ).build().also { soundPool ->
            soundPool.setOnLoadCompleteListener { _, _, status -> if (status == 0) loadedSounds++ }
            for (name in cueNames) {
                try { assets.openFd("flutter_assets/assets/audio/$name.wav").use { sounds[name] = soundPool.load(it, 1) } }
                catch (_: Exception) { /* Visual feedback remains complete if audio is unavailable. */ }
            }
        }
        presentation = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arcane_frontier/presentation").also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "preferences" -> result.success(prefs.getString("preferences", null))
                    "setPreferences" -> {
                        val value = call.arguments as? String
                        if (value == null || value.length > 8192) result.error("preferences", "Invalid preferences", null)
                        else if (prefs.edit().putString("preferences", value).commit()) result.success(null)
                        else result.error("preferences", "Preferences could not be saved", null)
                    }
                    "enableSound" -> result.success(loadedSounds == cueNames.size)
                    "sound" -> {
                        val args = call.arguments as? Map<*, *>
                        val cue = args?.get("cue") as? String
                        val gain = ((args?.get("gain") as? Number)?.toFloat() ?: 0f).coerceIn(0f, .8f)
                        sounds[cue]?.let { pool?.play(it, gain, gain, 1, 0, 1f) }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun emitPad(deviceId: Int) {
        if (padId != null && padId != deviceId) return
        padId = deviceId
        val mapped = buttons.toMutableList()
        mapped[6] = maxOf(mapped[6], leftTrigger)
        mapped[7] = maxOf(mapped[7], rightTrigger)
        presentation?.invokeMethod("pad", mapOf("id" to "$deviceId:${InputDevice.getDevice(deviceId)?.name ?: "Controller"}", "buttons" to mapped, "axes" to axes.toList()))
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val controller = event.source and InputDevice.SOURCE_GAMEPAD == InputDevice.SOURCE_GAMEPAD ||
            event.source and InputDevice.SOURCE_JOYSTICK == InputDevice.SOURCE_JOYSTICK
        val button = buttonMap[event.keyCode]
        if (controller && button != null) {
            if (padId != null && padId != event.deviceId) return true
            if (event.repeatCount == 0) {
                buttons[button] = if (event.action == KeyEvent.ACTION_UP) 0.0 else 1.0
                emitPad(event.deviceId)
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onGenericMotionEvent(event: MotionEvent): Boolean {
        if (event.source and InputDevice.SOURCE_JOYSTICK == InputDevice.SOURCE_JOYSTICK && event.action == MotionEvent.ACTION_MOVE) {
            if (padId != null && padId != event.deviceId) return true
            axes[0] = event.getAxisValue(MotionEvent.AXIS_X).toDouble()
            axes[1] = event.getAxisValue(MotionEvent.AXIS_Y).toDouble()
            axes[2] = event.getAxisValue(MotionEvent.AXIS_Z).toDouble()
            axes[3] = event.getAxisValue(MotionEvent.AXIS_RZ).toDouble()
            val hatX = event.getAxisValue(MotionEvent.AXIS_HAT_X)
            val hatY = event.getAxisValue(MotionEvent.AXIS_HAT_Y)
            buttons[12] = if (hatY < -.5) 1.0 else 0.0
            buttons[13] = if (hatY > .5) 1.0 else 0.0
            buttons[14] = if (hatX < -.5) 1.0 else 0.0
            buttons[15] = if (hatX > .5) 1.0 else 0.0
            leftTrigger = maxOf(event.getAxisValue(MotionEvent.AXIS_LTRIGGER), event.getAxisValue(MotionEvent.AXIS_BRAKE)).toDouble()
            rightTrigger = maxOf(event.getAxisValue(MotionEvent.AXIS_RTRIGGER), event.getAxisValue(MotionEvent.AXIS_GAS)).toDouble()
            emitPad(event.deviceId)
            return true
        }
        return super.onGenericMotionEvent(event)
    }
    private fun clearPad() {
        padId = null; buttons.fill(0.0); axes.fill(0.0); leftTrigger=0.0; rightTrigger=0.0
        presentation?.invokeMethod("pad", null)
    }
    override fun onInputDeviceAdded(deviceId: Int) {}
    override fun onInputDeviceChanged(deviceId: Int) { if (padId == deviceId) clearPad() }
    override fun onInputDeviceRemoved(deviceId: Int) { if (padId == deviceId) clearPad() }
    override fun onPause() { clearPad(); pool?.autoPause(); super.onPause() }
    override fun onResume() { super.onResume(); pool?.autoResume() }
    override fun onDestroy() {
        (getSystemService(Context.INPUT_SERVICE) as InputManager).unregisterInputDeviceListener(this)
        pool?.release(); pool = null; presentation?.setMethodCallHandler(null)
        super.onDestroy()
    }
}
