package com.polarthread.arcane_frontier

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.util.AtomicFile
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val save = AtomicFile(File(filesDir, "laboratory-v1.json"))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arcane_frontier/save")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> {
                        try {
                            result.success(String(save.readFully(), Charsets.UTF_8))
                        } catch (error: java.io.FileNotFoundException) {
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("save_read", "The saved study could not be read", null)
                        }
                    }
                    "write" -> {
                        val value = call.arguments as? String
                        if (value == null || value.length > 262144) {
                            result.error("save_size", "Invalid study save", null)
                        } else {
                            var stream: FileOutputStream? = null
                            try {
                                stream = save.startWrite()
                                stream.write(value.toByteArray(Charsets.UTF_8))
                                stream.fd.sync()
                                save.finishWrite(stream)
                                stream = null
                                check(save.readFully().contentEquals(value.toByteArray(Charsets.UTF_8))) {
                                    "Committed study did not match the requested save"
                                }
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
}
