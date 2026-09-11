package com.polarthread.fuse_garden

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }
}
