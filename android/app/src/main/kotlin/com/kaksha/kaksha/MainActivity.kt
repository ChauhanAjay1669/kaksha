package com.kaksha.kaksha

import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.usage.UsageStatsManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val PREFS_NAME = "kaksha_native_prefs"
        const val KEY_BLOCKER_ACTIVE = "blocker_active"
        const val KEY_BLOCKED_PACKAGES = "blocked_packages"
        const val KEY_STRICT_MODE = "strict_mode"
        const val KEY_FOCUS_END_MS = "focus_end_ms"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.kaksha.app/focus_blocker"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageStatsPermission" -> result.success(hasUsageStatsAccess())
                "openUsageStatsSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }
                "isAccessibilityEnabled" -> result.success(isAccessibilityServiceEnabled())
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }
                "startFocusBlocker" -> {
                    val packages = call.argument<List<String>>("blockedPackages") ?: emptyList()
                    val durationMin = call.argument<Int>("durationMinutes") ?: 25
                    val strictMode = call.argument<Boolean>("strictMode") ?: false
                    val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putBoolean(KEY_BLOCKER_ACTIVE, true)
                        .putStringSet(KEY_BLOCKED_PACKAGES, packages.toSet())
                        .putBoolean(KEY_STRICT_MODE, strictMode)
                        .putLong(KEY_FOCUS_END_MS, System.currentTimeMillis() + durationMin * 60_000L)
                        .apply()
                    result.success(true)
                }
                "stopFocusBlocker" -> {
                    getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
                        .putBoolean(KEY_BLOCKER_ACTIVE, false)
                        .putLong(KEY_FOCUS_END_MS, 0L)
                        .apply()
                    result.success(true)
                }
                "getInstalledApps" -> {
                    val pm = packageManager
                    val intent = Intent(Intent.ACTION_MAIN, null).apply {
                        addCategory(Intent.CATEGORY_LAUNCHER)
                    }
                    val apps = pm.queryIntentActivities(intent, 0)
                        .filter { it.activityInfo.packageName != packageName }
                        .map {
                            mapOf(
                                "packageName" to it.activityInfo.packageName,
                                "label" to it.loadLabel(pm).toString()
                            )
                        }
                        .distinctBy { it["packageName"] }
                        .sortedBy { it["label"]?.lowercase() }
                    result.success(apps)
                }
                "checkBlockedForeground" -> {
                    result.success(getBlockedForegroundPackage())
                }
                "bringToFront" -> {
                    val intent = Intent(this, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                    }
                    startActivity(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.kaksha.app/dnd"
        ).setMethodCallHandler { call, result ->
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "hasDndAccess" -> result.success(nm.isNotificationPolicyAccessGranted)
                "openDndSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                    result.success(null)
                }
                "setDndEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    if (nm.isNotificationPolicyAccessGranted) {
                        nm.setInterruptionFilter(
                            if (enabled) NotificationManager.INTERRUPTION_FILTER_PRIORITY
                            else NotificationManager.INTERRUPTION_FILTER_ALL
                        )
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.kaksha.app/widgets"
        ).setMethodCallHandler { call, result ->
            if (call.method == "updateWidgets") {
                val prefs = getSharedPreferences("kaksha_widget_prefs", Context.MODE_PRIVATE)
                prefs.edit()
                    .putString("todayClasses", call.argument<String>("todayClasses") ?: "No classes today")
                    .putString("nextTask", call.argument<String>("nextTask") ?: "All caught up")
                    .putString("focusSummary", call.argument<String>("focusSummary") ?: "Ready to focus")
                    .putString("progressSummary", call.argument<String>("progressSummary") ?: "0% complete")
                    .apply()
                refreshAllWidgets(this)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getBlockedForegroundPackage(): String? {
        if (!hasUsageStatsAccess()) return null
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_BLOCKER_ACTIVE, false)) return null
        val blocked = prefs.getStringSet(KEY_BLOCKED_PACKAGES, emptySet()) ?: emptySet()
        if (blocked.isEmpty()) return null

        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val end = System.currentTimeMillis()
        val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, end - 10_000L, end)
        val recent = stats?.maxByOrNull { it.lastTimeUsed }?.packageName ?: return null
        return if (blocked.contains(recent)) recent else null
    }

    private fun hasUsageStatsAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expected = ComponentName(this, KakshaBlockerAccessibilityService::class.java).flattenToString()
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.split(':').any { it.equals(expected, ignoreCase = true) }
    }

    private fun refreshAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val providers = listOf(
            TodayClassesWidgetProvider::class.java,
            NextTaskWidgetProvider::class.java,
            FocusTimerWidgetProvider::class.java,
            DailyProgressWidgetProvider::class.java
        )
        for (cls in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, cls))
            if (ids.isNotEmpty()) {
                val intent = Intent(context, cls).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                context.sendBroadcast(intent)
            }
        }
    }
}
