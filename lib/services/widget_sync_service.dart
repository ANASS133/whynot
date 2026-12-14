import 'dart:convert';

import 'package:flutter/services.dart';

/// Bridges Flutter state to native Android home-screen widgets via MethodChannel.
class WidgetSyncService {
  static const _channel = MethodChannel('com.example.whynot/widgets');

  /// Pushes current reminders, streak, pledge, and pinned reason to Android widgets.
  static Future<void> syncWidgets({
    required List<Map<String, String>> rotatingItems,
    required List<Map<String, String>> quranItems,
    required int streakStartMs,
    required bool pledgedToday,
    required int pledgeStreakCount,
    required String pinnedTitle,
    required String pinnedBody,
    required String pinnedSource,
  }) async {
    try {
      await _channel.invokeMethod<void>('syncWidgets', {
        'rotatingItemsJson': jsonEncode(rotatingItems),
        'quranItemsJson': jsonEncode(quranItems),
        'streakStartMs': streakStartMs,
        'pledgedToday': pledgedToday,
        'pledgeStreakCount': pledgeStreakCount,
        'pinnedTitle': pinnedTitle,
        'pinnedBody': pinnedBody,
        'pinnedSource': pinnedSource,
      });
    } catch (_) {
      // Safe no-op on non-Android targets and widget tests.
    }
  }

  /// Returns an action name if the app was cold-launched from an Android widget.
  static Future<String?> getInitialLaunchAction() async {
    try {
      return await _channel.invokeMethod<String>('getInitialLaunchAction');
    } catch (_) {
      return null;
    }
  }

  /// Listens for warm-start widget tap actions delivered while the app is alive.
  static void setLaunchActionHandler(void Function(String action) onAction) {
    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onLaunchAction') {
          final action = call.arguments?.toString();
          if (action != null && action.isNotEmpty) {
            onAction(action);
          }
        }
      });
    } catch (_) {
      // Ignore in test environments without platform messenger bindings.
    }
  }
}
