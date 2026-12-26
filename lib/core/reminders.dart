import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import 'local_data.dart';
import 'session.dart';

/// Local reminders for adhkar, the daily hadith, scholarships and prayer
/// alerts. Scheduling is best-effort: if the platform denies notifications or
/// the plugin is unavailable, the app keeps working and the toggle simply does
/// not fire anything.
class RemindersService {
  RemindersService._();

  static final RemindersService instance = RemindersService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void>? _initFuture;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<void> init() {
    if (_ready) return Future.value();
    return _initFuture ??= _init();
  }

  Future<void> _init() async {
    if (!_supported) {
      _ready = true;
      return;
    }
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Keep the package default; times still schedule in local wall clock.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_ilm'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _ready = true;
    } catch (_) {
      _ready = true;
    }
  }

  Future<bool> requestPermission() async {
    await init();
    if (!_supported) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await android?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await ios?.requestPermissions(alert: true, badge: true, sound: true);
        return granted ?? false;
      }
    } catch (_) {}
    return false;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'ilm_nafi_reminders',
          'Ilm Nafi reminders',
          channelDescription: 'Adhkar, hadith, prayer and scholarship reminders.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );

  Future<void> _daily({
    required int id,
    required String time,
    required String title,
    required String body,
    required String payload,
  }) async {
    await init();
    if (!_ready || !_supported) return;
    final parts = time.split(':');
    final hour = int.tryParse(parts.first) ?? 6;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    var next = tz.TZDateTime(tz.local, DateTime.now().year, DateTime.now().month,
        DateTime.now().day, hour, minute);
    if (next.isBefore(tz.TZDateTime.now(tz.local))) {
      next = next.add(const Duration(days: 1));
    }
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: next,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    } catch (_) {}
  }

  /// Rewrites every reminder from the saved preferences.
  Future<void> syncFromPrefs() async {
    final prefs = LocalData.instance;
    await init();
    if (!_ready || !_supported) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}

    if (prefs.reminderEnabled('adhkar_morning')) {
      await _daily(
        id: 1,
        time: prefs.reminderTime('adhkar_morning', '06:30'),
        title: 'Morning adhkar',
        body: 'Start your day with remembrance. Open Ilm Nafi to recite.',
        payload: 'adhkar:morning',
      );
    }
    if (prefs.reminderEnabled('adhkar_evening')) {
      await _daily(
        id: 2,
        time: prefs.reminderTime('adhkar_evening', '18:30'),
        title: 'Evening adhkar',
        body: 'A quiet moment of remembrance before the day ends.',
        payload: 'adhkar:evening',
      );
    }
    if (prefs.reminderEnabled('hadith_daily')) {
      await _daily(
        id: 3,
        time: prefs.reminderTime('hadith_daily', '08:00'),
        title: 'Hadith of the day',
        body: 'A narration from Sunnah.com is ready for you.',
        payload: 'hadith:daily',
      );
    }
    if (prefs.reminderEnabled('sunnah_fast')) {
      await _daily(
        id: 4,
        time: prefs.reminderTime('sunnah_fast', '20:00'),
        title: 'Sunnah fast tomorrow',
        body: 'Monday and Thursday are days of voluntary fasting.',
        payload: 'prayer:fast',
      );
    }
    if (prefs.reminderEnabled('scholarships')) {
      await _daily(
        id: 5,
        time: prefs.reminderTime('scholarships', '09:00'),
        title: 'Scholarship watch',
        body: 'Check saved opportunities and upcoming deadlines.',
        payload: 'scholarships',
      );
    }
    await _scheduleSavedDeadlines();
    await _scheduleCachedPrayerAlerts();
  }

  Future<void> _scheduleCachedPrayerAlerts() async {
    final cached = LocalData.instance.cachedPrayerTimes;
    if (cached == null) return;
    final prayer = SessionController.instance.settings.prayer;
    try {
      await schedulePrayerAlerts(
        PrayerTimes.fromJson(cached),
        beforeMinutes: prayer?.alerts.beforeMinutes ?? 0,
      );
    } catch (_) {}
  }

  Future<void> _scheduleSavedDeadlines() async {
    if (!LocalData.instance.reminderEnabled('scholarships')) return;
    var id = 300;
    for (final snapshot in LocalData.instance.savedScholarships) {
      final deadline = DateTime.tryParse('${snapshot['deadline_date'] ?? ''}');
      if (deadline == null) continue;
      final when = DateTime(deadline.year, deadline.month, deadline.day, 9)
          .subtract(const Duration(days: 3));
      if (when.isBefore(DateTime.now())) continue;
      try {
        await _plugin.zonedSchedule(
          id: id++,
          title: 'Scholarship deadline approaching',
          body: '${snapshot['title'] ?? 'A saved scholarship'} closes soon.',
          scheduledDate: tz.TZDateTime.from(when, tz.local),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'scholarships',
        );
      } catch (_) {}
    }
  }

  /// Schedules today's five prayer alerts at their calculated times (minus the
  /// user's chosen lead time). Only future times are kept.
  Future<void> schedulePrayerAlerts(PrayerTimes times, {int beforeMinutes = 0}) async {
    if (!_supported) return;
    final prefs = LocalData.instance;
    if (!prefs.reminderEnabled('prayer_alerts')) return;
    await init();
    if (!_ready) return;
    var id = 100;
    for (final name in PrayerTimes.order) {
      final moment = times.moment(name);
      if (moment == null) continue;
      final parsed = DateTime.tryParse(moment.utc);
      if (parsed == null) continue;
      final local = parsed.toLocal().subtract(Duration(minutes: beforeMinutes));
      if (local.isBefore(DateTime.now())) continue;
      final scheduled = tz.TZDateTime.from(local, tz.local);
      try {
        await _plugin.zonedSchedule(
          id: id++,
          title: '${_titleCase(name)} prayer',
          body: beforeMinutes > 0
              ? '$beforeMinutes minutes until ${_titleCase(name)}.'
              : 'It is time for ${_titleCase(name)}.',
          scheduledDate: scheduled,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'prayer:$name',
        );
      } catch (_) {}
    }
  }

  String _titleCase(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
}
