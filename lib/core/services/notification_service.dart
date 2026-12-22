import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Local notifications for challenge alerts (new invite and finished results).
/// Safe to construct on platforms or tests without a native notification channel.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  void Function(String route)? _onTap;
  final _ready = Completer<void>();

  /// Completes when [init] has finished (successfully or not).
  Future<void> get ready => _ready.future;

  Future<void> init({required void Function(String route) onTap}) async {
    _onTap = onTap;
    if (_initialized || kIsWeb) {
      if (!_ready.isCompleted) _ready.complete();
      return;
    }
    await _setLocalTimezone();
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        linux: LinuxInitializationSettings(
          defaultActionName: 'Open Quiz Arena',
        ),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            _onTap?.call(payload);
          }
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
    if (!_ready.isCompleted) _ready.complete();
  }

  // Scheduled times use the phone's time zone (UTC if it cannot be read).
  Future<void> _setLocalTimezone() async {
    try {
      tz_data.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      debugPrint('Local time zone unavailable: $e');
    }
  }

  /// Asks for notification permission (Android 13+). True when allowed.
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// Shows a notification every day at [first]'s time, starting at [first].
  /// Inexact timing, so no exact-alarm permission is needed. Using the same
  /// [id] again replaces the old schedule.
  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required DateTime first,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime(
          tz.local,
          first.year,
          first.month,
          first.day,
          first.hour,
          first.minute,
        ),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'quiz_arena_reminders',
            'Reminders',
            channelDescription: 'Daily challenge and streak reminders.',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Could not schedule notification: $e');
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Could not cancel notification: $e');
    }
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'quiz_arena_challenges',
          'Arena Challenges',
          channelDescription:
              'Alerts when a friend sends a challenge or finishes one.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        linux: LinuxNotificationDetails(),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Could not display notification: $e');
    }
  }

  /// Exposed for tests to verify deep-link routing on tap.
  void handleTap(String payload) {
    if (payload.isNotEmpty) _onTap?.call(payload);
  }
}
