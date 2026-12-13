package com.kaksha.kaksha

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            val prefs = context.getSharedPreferences(MainActivity.PREFS_NAME, Context.MODE_PRIVATE)
            val endMs = prefs.getLong(MainActivity.KEY_FOCUS_END_MS, 0L)
            if (endMs > 0L && System.currentTimeMillis() > endMs) {
                prefs.edit().putBoolean(MainActivity.KEY_BLOCKER_ACTIVE, false).apply()
            }
        }
    }
}
