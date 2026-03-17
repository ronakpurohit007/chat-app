package com.ronak.flutter_chat_app

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.ronak.flutter_chat_app/icon"

    private val allAliases = listOf(
        "com.ronak.flutter_chat_app.DefaultIcon",
        "com.ronak.flutter_chat_app.Icon1",
        "com.ronak.flutter_chat_app.Icon2",
        "com.ronak.flutter_chat_app.Icon3",
        "com.ronak.flutter_chat_app.Icon4",
        "com.ronak.flutter_chat_app.Icon5",
    )

    // The main activity component (has the original launcher intent-filter)
    private val mainActivity = "com.ronak.flutter_chat_app.MainActivity"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setIcon" -> {
                        val iconName = call.argument<String>("iconName")
                        if (iconName == null) {
                            result.error("INVALID", "iconName is null", null)
                            return@setMethodCallHandler
                        }
                        try {
                            setAppIcon(iconName)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun setAppIcon(aliasShortName: String) {
    val pm = packageManager

    // Disable all aliases
    for (alias in allAliases) {
        pm.setComponentEnabledSetting(
            ComponentName(this, alias),
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP
        )
    }

    if (aliasShortName == "DefaultIcon") {
        // Restore original MainActivity launcher icon
        pm.setComponentEnabledSetting(
            ComponentName(this, "com.ronak.flutter_chat_app.MainActivity"),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
    } else {
        // Hide MainActivity's launcher entry, show selected alias instead
        pm.setComponentEnabledSetting(
            ComponentName(this, "com.ronak.flutter_chat_app.MainActivity"),
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP
        )
        pm.setComponentEnabledSetting(
            ComponentName(this, "com.ronak.flutter_chat_app.$aliasShortName"),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
    }
}
}