import 'package:flutter/services.dart';

class InstalledAppInfo {
  const InstalledAppInfo({required this.packageName, required this.label});
  final String packageName;
  final String label;
}

class NativeBridgeService {
  NativeBridgeService._();
  static final NativeBridgeService instance = NativeBridgeService._();

  static const _blockerChannel = MethodChannel('com.kaksha.app/focus_blocker');
  static const _dndChannel = MethodChannel('com.kaksha.app/dnd');
  static const _widgetChannel = MethodChannel('com.kaksha.app/widgets');

  Future<bool> hasUsageStatsPermission() async {
    try {
      return await _blockerChannel.invokeMethod<bool>('hasUsageStatsPermission') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openUsageStatsSettings() async {
    try {
      await _blockerChannel.invokeMethod('openUsageStatsSettings');
    } on MissingPluginException {}
  }

  Future<bool> isAccessibilityEnabled() async {
    try {
      return await _blockerChannel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _blockerChannel.invokeMethod('openAccessibilitySettings');
    } on MissingPluginException {}
  }

  Future<bool> hasDndAccess() async {
    try {
      return await _dndChannel.invokeMethod<bool>('hasDndAccess') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openDndSettings() async {
    try {
      await _dndChannel.invokeMethod('openDndSettings');
    } on MissingPluginException {}
  }

  Future<void> setDndEnabled(bool enabled) async {
    try {
      await _dndChannel.invokeMethod('setDndEnabled', {'enabled': enabled});
    } on MissingPluginException {}
  }

  Future<void> startFocusBlocker({
    required List<String> blockedPackages,
    required int durationMinutes,
    required bool strictMode,
  }) async {
    try {
      await _blockerChannel.invokeMethod('startFocusBlocker', {
        'blockedPackages': blockedPackages,
        'durationMinutes': durationMinutes,
        'strictMode': strictMode,
      });
    } on MissingPluginException {}
  }

  Future<void> stopFocusBlocker() async {
    try {
      await _blockerChannel.invokeMethod('stopFocusBlocker');
    } on MissingPluginException {}
  }

  Future<String?> checkBlockedForeground() async {
    try {
      return await _blockerChannel.invokeMethod<String>('checkBlockedForeground');
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> bringToFront() async {
    try {
      await _blockerChannel.invokeMethod('bringToFront');
    } on MissingPluginException {}
  }

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final raw = await _blockerChannel.invokeMethod<List<dynamic>>(
        'getInstalledApps',
      );
      if (raw == null) return const [];
      return raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return InstalledAppInfo(
          packageName: m['packageName'] as String,
          label: m['label'] as String,
        );
      }).toList();
    } on MissingPluginException {
      return const [];
    }
  }

  Future<void> updateHomeWidgets({
    required String todayClassesSummary,
    required String nextTaskTitle,
    required String focusSummary,
    required String progressSummary,
  }) async {
    try {
      await _widgetChannel.invokeMethod('updateWidgets', {
        'todayClasses': todayClassesSummary,
        'nextTask': nextTaskTitle,
        'focusSummary': focusSummary,
        'progressSummary': progressSummary,
      });
    } on MissingPluginException {}
  }
}
