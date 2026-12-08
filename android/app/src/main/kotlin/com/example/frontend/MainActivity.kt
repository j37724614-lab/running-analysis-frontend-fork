package com.example.frontend

import android.os.StatFs
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // The space left on the phone, for the record room's low-storage warning
    // (lib/feature/record/storage/free_storage_nonweb.dart).
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "running_analysis/storage_space")
            .setMethodCallHandler { call, result ->
                if (call.method == "getFreeBytes") {
                    result.success(StatFs(filesDir.path).availableBytes)
                } else {
                    result.notImplemented()
                }
            }
        // Keeps the screen from locking while the record page is open: a locked phone turns its
        // camera off and drops out of the room (lib/feature/record/screen_awake/).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "running_analysis/screen_awake")
            .setMethodCallHandler { call, result ->
                val enabled = call.argument<Boolean>("enabled")
                if (call.method == "setEnabled" && enabled != null) {
                    runOnUiThread {
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
