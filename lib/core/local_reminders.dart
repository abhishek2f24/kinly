import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules and cancels one-time, on-device reminders for Bills (due date)
/// and Moments (target date). Purely client-side via
/// `flutter_local_notifications`'s `zonedSchedule` — no server/cron involved.
///
/// Reuses a single [FlutterLocalNotificationsPlugin] instance (a second
/// instance would double-init the platform channel and can conflict with
/// [FcmService]'s instance, so this class owns its own dedicated "Reminders"
/// channel rather than touching FcmService's `activity_updates` channel).
class LocalReminders {
  LocalReminders._();

  static final LocalReminders instance = LocalReminders._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _androidChannel = AndroidNotificationChannel(
    'reminders',
    'Reminders',
    description: 'Bill due dates and upcoming moments.',
    importance: Importance.high,
  );

  bool _initialized = false;

  /// Initializes the plugin instance and the timezone database. Safe to call
  /// multiple times; only runs once. Call once from `main.dart`.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.local);
    } catch (e) {
      debugPrint('LocalReminders: timezone init failed: $e');
    }

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      await _plugin.initialize(initSettings);

      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_androidChannel);
    } catch (e) {
      debugPrint('LocalReminders: plugin init failed: $e');
    }
  }

  /// Schedules a one-time local notification at [scheduledDate]. If that
  /// moment has already passed, the notification fires ASAP instead of being
  /// silently dropped. Any failure (permissions, plugin error, uninitialized
  /// timezone db, etc.) is swallowed so it never blocks the caller's save
  /// flow — scheduling a reminder is best-effort, not a save precondition.
  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      await initialize();

      var when = tz.TZDateTime.from(scheduledDate, tz.local);
      final now = tz.TZDateTime.now(tz.local);
      if (when.isBefore(now)) {
        when = now.add(const Duration(seconds: 5));
      }

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannel.id,
            _androidChannel.name,
            channelDescription: _androidChannel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('LocalReminders: scheduleReminder failed for id=$id: $e');
    }
  }

  /// Cancels a previously scheduled reminder. Never throws.
  Future<void> cancelReminder(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('LocalReminders: cancelReminder failed for id=$id: $e');
    }
  }

  /// Derives a stable, deterministic 31-bit int id from an entity's UUID
  /// string, so scheduling/cancelling the same item's reminder is consistent
  /// across app runs (`zonedSchedule`/`cancel` need an int id, not a UUID).
  static int idFromUuid(String uuid) {
    // Simple, stable string hash (djb2), masked to stay within a safe
    // platform-independent 31-bit positive int range.
    var hash = 5381;
    for (final unit in uuid.codeUnits) {
      hash = ((hash << 5) + hash + unit) & 0x7fffffff;
    }
    return hash;
  }
}
