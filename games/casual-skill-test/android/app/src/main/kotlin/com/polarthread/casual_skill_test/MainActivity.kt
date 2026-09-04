package com.polarthread.casual_skill_test

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "games_factory/shardsway_progress",
        ).setMethodCallHandler { call, result ->
            val preferences = getSharedPreferences("shardsway_progress", MODE_PRIVATE)
            when (call.method) {
                "load" -> result.success(
                    mapOf(
                        "bestScore" to preferences.getInt("bestScore", 0),
                        "runNumber" to preferences.getInt("runNumber", 0),
                        "tutorialComplete" to preferences.getBoolean("tutorialComplete", false),
                    ),
                )
                "save" -> {
                    val bestScore = call.argument<Int>("bestScore") ?: 0
                    val runNumber = call.argument<Int>("runNumber") ?: 0
                    val tutorialComplete = call.argument<Boolean>("tutorialComplete") ?: false
                    preferences.edit()
                        .putInt("bestScore", bestScore.coerceIn(0, 1_000_000_000))
                        .putInt("runNumber", runNumber.coerceIn(0, 1_000_000_000))
                        .putBoolean("tutorialComplete", tutorialComplete)
                        .apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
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
}
