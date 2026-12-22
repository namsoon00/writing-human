package com.writinghuman.writing_human

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Google Play owns both update availability and the installation confirmation. */
internal class AppManagement(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "writing_human/app_management")
    private val manager = AppUpdateManagerFactory.create(activity)
    private val preferences = activity.getSharedPreferences("app_management", Context.MODE_PRIVATE)
    private val options = AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build()
    private val requestCode = 19024
    private var requesting = false
    private var disposed = false

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> result.success(info())
                "checkUpdate" -> check(result)
                "setAlerts" -> {
                    val enabled = call.arguments as? Boolean
                    if (enabled != null && preferences.edit().putBoolean("alerts", enabled).commit()) {
                        result.success(null)
                    } else {
                        result.error("settings", "Could not save the update notification setting", null)
                    }
                }
                "startUpdate" -> start(result)
                "openStore" -> result.success(if (openStore()) "opened" else "unavailable")
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun info(): Map<String, Any> {
        val packageInfo = activity.packageManager.getPackageInfo(activity.packageName, 0)
        val build = if (Build.VERSION.SDK_INT >= 28) packageInfo.longVersionCode else packageInfo.versionCode.toLong()
        return mapOf(
            "version" to packageInfo.versionName.orEmpty(),
            "build" to build.toString(),
            "storeName" to "Google Play",
            "nativeCheck" to true,
            "alerts" to preferences.getBoolean("alerts", true)
        )
    }

    private fun check(result: MethodChannel.Result) {
        manager.appUpdateInfo.addOnSuccessListener { update ->
            result.success(when (update.updateAvailability()) {
                UpdateAvailability.UPDATE_AVAILABLE,
                UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS -> "available"
                UpdateAvailability.UPDATE_NOT_AVAILABLE -> "current"
                else -> "unavailable"
            })
        }.addOnFailureListener { result.error("check", "Google Play could not check for updates", null) }
    }

    private fun start(result: MethodChannel.Result) {
        if (requesting) {
            result.success("unavailable")
            return
        }
        requesting = true
        manager.appUpdateInfo.addOnSuccessListener { update ->
            val availability = update.updateAvailability()
            if (disposed || activity.isFinishing) {
                requesting = false
                result.success("unavailable")
            } else if (availability == UpdateAvailability.UPDATE_NOT_AVAILABLE) {
                requesting = false
                result.success("current")
            } else {
                val started = if (update.isUpdateTypeAllowed(options)) launch(update) else false
                if (started) preferences.edit().putBoolean("updateStarted", true).apply()
                requesting = false
                result.success(if (started) "started" else if (openStore()) "opened" else "unavailable")
            }
        }.addOnFailureListener {
            requesting = false
            result.success(if (!disposed && openStore()) "opened" else "unavailable")
        }
    }

    // FlutterActivity uses Activity's request-code API, rather than ComponentActivity's launcher.
    private fun launch(update: AppUpdateInfo): Boolean = runCatching {
        manager.startUpdateFlowForResult(update, activity, options, requestCode)
    }.getOrDefault(false)

    fun resume() {
        if (requesting || disposed || !preferences.getBoolean("updateStarted", false)) return
        manager.appUpdateInfo.addOnSuccessListener { update ->
            // Only resume a flow explicitly started earlier by the user.
            if (disposed || requesting || activity.isFinishing) return@addOnSuccessListener
            if (update.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS) {
                launch(update)
            } else {
                preferences.edit().remove("updateStarted").apply()
            }
        }
    }

    private fun openStore(): Boolean {
        val packageId = activity.packageName
        val play = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$packageId"))
            .setPackage("com.android.vending")
        if (runCatching { activity.startActivity(play) }.isSuccess) return true
        return runCatching {
            activity.startActivity(Intent(Intent.ACTION_VIEW,
                Uri.parse("https://play.google.com/store/apps/details?id=$packageId")))
        }.isSuccess
    }

    fun dispose() {
        disposed = true
        channel.setMethodCallHandler(null)
    }
}
