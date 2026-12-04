package com.example.mobile

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.mobile/maps")
            .setMethodCallHandler { call, result ->
                if (call.method != "openDirections") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val placeId = call.argument<String>("placeId")
                val destination = call.argument<String>("destination")
                if (placeId.isNullOrBlank() || destination.isNullOrBlank()) {
                    result.success(false)
                    return@setMethodCallHandler
                }

                // Android mở liên kết bằng Google Maps hoặc trình duyệt có sẵn.
                val mapsUri = Uri.Builder()
                    .scheme("https")
                    .authority("www.google.com")
                    .path("/maps/dir/")
                    .appendQueryParameter("api", "1")
                    .appendQueryParameter("destination", destination)
                    .appendQueryParameter("destination_place_id", placeId)
                    .build()
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, mapsUri))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            }
    }
}
