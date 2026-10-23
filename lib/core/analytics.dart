import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Thin wrapper around Firebase Analytics — every call is best-effort and
/// swallows its own errors, so analytics can never crash or block a real
/// user action (same defensive pattern as [LocalReminders]).
class Analytics {
  Analytics._();

  static final FirebaseAnalytics _instance = FirebaseAnalytics.instance;

  static Future<void> logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    try {
      await _instance.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('Analytics.logEvent($name) failed: $e');
    }
  }

  static Future<void> setUserId(String? userId) async {
    try {
      await _instance.setUserId(id: userId);
    } catch (e) {
      debugPrint('Analytics.setUserId failed: $e');
    }
  }
}
