package com.kaksha.kaksha

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

/**
 * Opt-in AccessibilityService used strictly during user-started Focus sessions
 * to detect foreground window switches to blocked distracting packages.
 * Does not read screen text, passwords, or unrelated content.
 */
class KakshaBlockerAccessibilityService : AccessibilityService() {
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            return
        }
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName) return

        val prefs = getSharedPreferences(MainActivity.PREFS_NAME, Context.MODE_PRIVATE)
        val active = prefs.getBoolean(MainActivity.KEY_BLOCKER_ACTIVE, false)
        if (!active) return

        val endMs = prefs.getLong(MainActivity.KEY_FOCUS_END_MS, 0L)
        if (endMs > 0L && System.currentTimeMillis() > endMs) {
            prefs.edit().putBoolean(MainActivity.KEY_BLOCKER_ACTIVE, false).apply()
            return
        }

        val blocked = prefs.getStringSet(MainActivity.KEY_BLOCKED_PACKAGES, emptySet()) ?: emptySet()
        if (blocked.contains(pkg)) {
            val backToKaksha = Intent(this, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            startActivity(backToKaksha)
        }
    }

    override fun onInterrupt() {}
}
