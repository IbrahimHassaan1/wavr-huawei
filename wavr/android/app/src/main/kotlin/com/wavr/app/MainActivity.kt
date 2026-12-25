package com.wavr.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.wavr.app/battery"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getManufacturer" -> {
                    result.success(Build.MANUFACTURER ?: "")
                }

                "isIgnoringBatteryOptimizations" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    val ignoring = pm.isIgnoringBatteryOptimizations(packageName)
                    result.success(ignoring)
                }

                "requestIgnoreBatteryOptimizations" -> {
                    try {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                        intent.data = Uri.parse("package:$packageName")
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("UNAVAILABLE", "Could not open battery settings", e.message)
                    }
                }

                "openHuaweiLaunchSettings" -> {
                    // EMUI's dedicated "App launch" management screen.
                    // Component differs slightly across EMUI versions, so
                    // we try the common ones and fall back to the generic
                    // app details page if none resolve.
                    val candidates = listOf(
                        Intent().setClassName(
                            "com.huawei.systemmanager",
                            "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                        ),
                        Intent().setClassName(
                            "com.huawei.systemmanager",
                            "com.huawei.systemmanager.optimize.process.ProtectActivity"
                        ),
                        Intent().setClassName(
                            "com.huawei.systemmanager",
                            "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity"
                        )
                    )

                    var launched = false
                    for (intent in candidates) {
                        try {
                            startActivity(intent)
                            launched = true
                            break
                        } catch (e: Exception) {
                            // try next candidate
                        }
                    }

                    if (!launched) {
                        // Fallback: generic app info screen
                        val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                        fallback.data = Uri.parse("package:$packageName")
                        startActivity(fallback)
                    }
                    result.success(launched)
                }

                else -> result.notImplemented()
            }
        }
    }
}
