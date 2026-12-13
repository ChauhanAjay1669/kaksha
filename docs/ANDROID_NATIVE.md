# Kaksha — Android Native & Release Optimization Architecture

Native Android code is written in **Kotlin** under `android/app/src/main/kotlin/com/kaksha/app/` and integrated via `MethodChannel` and `EventChannel`.

---

## 1. Platform Channels

| Channel | Type | Phase | Purpose |
|---|---|---|---|
| `com.kaksha.app/focus_blocker` | `MethodChannel` | Phase 2 | Start/stop focus blocker, check/open UsageStats, Accessibility, Overlay, DND settings, get installed launchable apps locally |
| `com.kaksha.app/focus_events` | `EventChannel` | Phase 2 | Stream focus timer ticks, blocked-app intercept events, strict-mode state |
| `com.kaksha.app/dnd` | `MethodChannel` | Phase 2 | Query `NotificationManager.isNotificationPolicyAccessGranted`, toggle DND during focus/class hours |
| `com.kaksha.app/widgets` | `MethodChannel` | Phase 3 | Trigger immediate `AppWidgetManager` update when classes/tasks/focus change |

---

## 2. Native Services & Receivers (Phased)

### Phase 1 (Core)
- **Local Notifications & Boot Reschedule:** `flutter_local_notifications` + lightweight `BootCompletedReceiver` (`RECEIVE_BOOT_COMPLETED`) that reschedules upcoming local reminders after device reboot without starting a persistent background service.

### Phase 2 (Focus Mode & App Blocker)
- **Foreground Focus Service (`FocusForegroundService`):** Runs **only** while an active Focus/Pomodoro session or App Blocker is running. Displays a persistent low-priority notification with remaining time and an emergency exit/stop path.
- **`UsageStatsManager` (`UsageStatsHelper`):** Primary mechanism to detect the current foreground package on a short adaptive interval *only during active Focus sessions*. Never uploads package names or usage stats.
- **`AccessibilityService` (`KakshaBlockerAccessibilityService`):** Optional fallback/fast-intercept service used **strictly** when the user explicitly enables App Blocker and grants Accessibility permission after reading the full disclosure. Listens only to `TYPE_WINDOW_STATE_CHANGED` to show the Focus Overlay when a blocked package is opened. Never reads screen text, passwords, or unrelated UI content.
- **`NotificationListenerService` (`KakshaNotificationListener`):** Optional, user-activated service to silence non-VIP notifications during Focus Mode and summarize them afterward.
- **`NotificationManager` DND Access:** Used only when user enables auto-silent during Focus or Class hours; never silently enabled.
- **Strict Mode:** Supports cooldown, typing challenge, or local PIN before ending a focus session early, plus persistence across reboot via `SharedPreferences` + `BootCompletedReceiver`. Always preserves emergency phone/dialer and settings access so the user is never trapped.
- **Private DNS Educational Guide:** In-app step-by-step guide to Android's native Private DNS settings (e.g., family-safe/distraction-free DNS) without building a custom VPN.

### Phase 3 (Home Screen Widgets)
Native `AppWidgetProvider`s reading directly from local SQLite/SharedPreferences cache (no continuous polling):
1. `TodayClassesWidgetProvider`
2. `NextClassWidgetProvider` (or combined Next Task / Next Class)
3. `PendingTasksWidgetProvider`
4. `FocusTimerWidgetProvider`
5. `DailyProgressWidgetProvider`

---

## 3. Android Release & APK Size Optimization

Target: Release APK **< 15 MB** per ABI where technically feasible, Cold Start **< 1 second** on 4 GB RAM budget devices.

### `android/app/build.gradle.kts` Configuration
- `isMinifyEnabled = true` (R8 full mode)
- `isShrinkResources = true`
- `splits { abi { isEnable = true; reset(); include("arm64-v8a", "armeabi-v7a"); isUniversalApk = false } }` for split APKs
- `bundle { ... }` AAB build for Play Store delivery
- `minSdk = 24` (Android 7.0), `targetSdk = 35` / `compileSdk = 35` (validated against installed SDKs)
- Subset/optimize bundled font weights (only 400, 500, 600, 700 for Inter; Regular + SemiBold for Devanagari/Gujarati) and compress any raster assets to WebP.

> **Measurement Rule:** We will measure the actual `app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, and `app-release.aab` outputs after building Phase 1 and report exact byte/MB sizes honestly.
