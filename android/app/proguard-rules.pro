# Keep Flutter & plugin classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep flutter_local_notifications scheduled receivers & models
-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**

# Flutter deferred components (not used)
-dontwarn com.google.android.play.core.**
