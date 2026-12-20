package com.watchvault.watchvault

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var profilePhotos: ProfilePhotos

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        profilePhotos = ProfilePhotos(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "watchvault/trailer")
            .setMethodCallHandler { call, result ->
                val url = (call.arguments as? String)?.let(Uri::parse)
                if (call.method != "open") {
                    result.notImplemented()
                } else if (url?.scheme != "https" || url.host !in setOf("www.youtube.com", "vimeo.com")) {
                    result.success(false)
                } else {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, url))
                        result.success(true)
                    } catch (_: ActivityNotFoundException) {
                        result.success(false)
                    }
                }
            }
        val preferences = getSharedPreferences("watchvault_settings", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "watchvault/appearance")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> result.success(preferences.getString("appearance", null))
                    "write" -> {
                        val mode = call.arguments as? String
                        if (mode !in setOf("system", "dark", "light")) {
                            result.error("invalid_mode", "Unsupported appearance mode.", null)
                        } else if (preferences.edit().putString("appearance", mode).commit()) {
                            result.success(null)
                        } else {
                            result.error("save_failed", "Could not save appearance.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (::profilePhotos.isInitialized) profilePhotos.onActivityResult(requestCode, resultCode, data)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (::profilePhotos.isInitialized) profilePhotos.close()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
