# Kaksha — Privacy, Security & Play Store Compliance

## 1. Core Privacy Guarantees
- **Offline-First & Account-Free:** Every core academic, task, exam, practice, roadmap, cheatsheet, and calculator feature works with zero internet access and zero login.
- **No Silent Telemetry:** No analytics SDKs, ad SDKs, or personal data collection.
- **No App/Usage Exfiltration:** Installed app lists and `UsageStatsManager` foreground checks used by Phase 2 App Blocker never leave the device.
- **No Secrets in Client:** `SUPABASE_SERVICE_ROLE_KEY`, database passwords, and `CLOUDINARY_API_SECRET` are never embedded in the Flutter codebase.

---

## 2. Sensitive Permission Disclosure Flows

No sensitive permission is requested at onboarding or app launch. Each permission is requested **only** when the user activates the corresponding feature and taps "Continue" on a dedicated disclosure dialog/screen stating:
1. Why the permission is needed.
2. Exactly what data is accessed.
3. How it is used locally.
4. Confirmation that zero data leaves the device.
5. How to disable it at any time.

| Permission | Feature | Disclosure Summary |
|---|---|---|
| `POST_NOTIFICATIONS` (API 33+) | Class, Task, Exam & Revision Reminders | Needed to show local reminders on your device. No data is sent externally. |
| `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` | Exact Class/Exam Alerts | Optional; falls back to inexact reminders if denied. |
| `PACKAGE_USAGE_STATS` (Phase 2) | App Blocker | Checks which app is currently in the foreground during an active Focus session so distracting apps can be blocked. Never stored or uploaded. |
| `BIND_ACCESSIBILITY_SERVICE` (Phase 2) | App Blocker Overlay | Detects window switches to blocked apps during Focus Mode to display the focus overlay. Does not read screen text, keystrokes, or personal content. |
| `BIND_NOTIFICATION_LISTENER_SERVICE` (Phase 2) | Focus Notification Silencing | Temporarily holds non-VIP notifications during Focus Mode and shows a local summary afterward. |
| `ACCESS_NOTIFICATION_POLICY` (Phase 2) | DND Auto-Silent | Lets Kaksha enable Do Not Disturb during Focus or scheduled classes when you turn it on. |

---

## 3. Security Boundaries
- **Admin Question Manager PIN:** Explicitly documented in-app and in code as a **local content-management lock** to prevent accidental edits on a shared device—never treated as server-side authentication.
- **Supabase RLS (Phase 4):** All server-side authorization relies on `auth.uid()` and the server-side `admin_users` table (`is_admin()`).
- **JSON Backup & Restore:** Backups include `schemaVersion` and `formatVersion`. Imports are parsed and schema-validated in memory before opening a database transaction, so a corrupt or invalid file never destroys existing local data.

---

## 4. In-App Privacy & Info Pages
1. Privacy Policy (`/settings/privacy`)
2. Terms of Use
3. Permission Information (`/settings/permissions`)
4. Cloud Sync Information
5. Data Backup Information
6. Open Source Licenses (`showLicensePage`)

---

## 5. Google Play Console Declaration Templates (Draft — Verify Before Submission)

- **AccessibilityService Declaration (Phase 2):**  
  *"Kaksha uses AccessibilityService solely for its opt-in Student Focus App Blocker feature. When a student starts a Focus session, the service listens only to foreground window change events (`TYPE_WINDOW_STATE_CHANGED`) to detect if a user-selected distracting app (e.g., social media or games) was opened, and displays a local focus reminder overlay. Kaksha does not read screen content, capture keystrokes, modify settings, or transmit any data off the device."*
- **Data Safety (Phase 1 Offline):**  
  *No data collected or shared with third parties when using offline mode. Optional Cloud Sync (Phase 4) encrypts user-initiated backups in transit via HTTPS to the user's authenticated Supabase account, with user-controlled deletion.*
