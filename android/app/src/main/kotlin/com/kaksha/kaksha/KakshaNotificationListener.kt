package com.kaksha.kaksha

import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Opt-in NotificationListenerService to silence distracting non-system
 * notifications while an active Focus session is running.
 */
class KakshaNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null || sbn.packageName == packageName) return
        val prefs = getSharedPreferences(MainActivity.PREFS_NAME, Context.MODE_PRIVATE)
        val active = prefs.getBoolean(MainActivity.KEY_BLOCKER_ACTIVE, false)
        if (!active) return

        val blocked = prefs.getStringSet(MainActivity.KEY_BLOCKED_PACKAGES, emptySet()) ?: emptySet()
        if (blocked.contains(sbn.packageName)) {
            cancelNotification(sbn.key)
        }
    }
}
