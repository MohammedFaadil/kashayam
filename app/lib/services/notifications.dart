import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/store.dart';
import 'reminder_plan.dart';

/// A reminder the user interacted with: which routine day and cup, and the button pressed.
class ReminderTap {
  ReminderTap(this.subId, this.day, this.slot, this.action);
  final String subId, action;
  final int day, slot;
}

class NotificationStatus {
  const NotificationStatus({this.allowed = false, this.exactAllowed = false, this.waiting = 0});
  final bool allowed, exactAllowed;
  final int waiting; // reminders currently queued on the phone
}

/// Local phone reminders. "On time" mode uses exact alarms when the customer allows them;
/// otherwise Android may deliver a reminder a few minutes late to save battery.
class Notifications {
  Notifications._();
  static final instance = Notifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final taps = StreamController<ReminderTap>.broadcast();
  ReminderTap? launchTap;
  bool _ready = false;
  Future<void> _queue = Future.value();
  final Map<String, String> _pictures = {};

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_notification')),
        onDidReceiveNotificationResponse: (r) {
          final tap = _parse(r);
          if (tap != null) taps.add(tap);
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true && launch!.notificationResponse != null) {
        launchTap = _parse(launch.notificationResponse!);
      }
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  ReminderTap? _parse(NotificationResponse r) {
    final p = (r.payload ?? '').split('|');
    if (p.length != 3) return null;
    return ReminderTap(p[0], int.tryParse(p[1]) ?? 0, int.tryParse(p[2]) ?? 0, r.actionId ?? '');
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async {
    if (!_ready) return false;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  /// Opens Android's "Alarms & reminders" permission if needed.
  Future<bool> requestExact() async {
    if (!_ready) return false;
    if (await _android?.canScheduleExactNotifications() ?? false) return true;
    await _android?.requestExactAlarmsPermission();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  Future<NotificationStatus> status() async {
    if (!_ready) return const NotificationStatus();
    try {
      return NotificationStatus(
        allowed: await _android?.areNotificationsEnabled() ?? false,
        exactAllowed: await _android?.canScheduleExactNotifications() ?? false,
        waiting: (await _plugin.pendingNotificationRequests()).length,
      );
    } catch (_) {
      return const NotificationStatus();
    }
  }

  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
  }

  /// A herb photo copied out of the app so Android can show it inside the reminder.
  Future<String?> _picture(String asset) async {
    if (asset.isEmpty) return null;
    if (!asset.startsWith('assets/')) return File(asset).existsSync() ? asset : null;
    final cached = _pictures[asset];
    if (cached != null) return cached;
    try {
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}/${asset.split('/').last}');
      if (!file.existsSync()) {
        final data = await rootBundle.load(asset);
        await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      }
      return _pictures[asset] = file.path;
    } catch (_) {
      return null;
    }
  }

  NotificationDetails _details(AppState s, {bool cupActions = true, String body = '', String? picture}) {
    // Android channels fix sound and vibration at creation, so each combination gets its own channel.
    final channel = cupActions ? 'cups_${s.sound ? 1 : 0}${s.vibration ? 1 : 0}' : 'plan_${s.sound ? 1 : 0}${s.vibration ? 1 : 0}';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel,
        cupActions ? 'Cup reminders' : 'Box and order updates',
        channelDescription: cupActions ? 'Reminds you when a Kashayam cup is due' : 'Updates about your box and routine',
        importance: Importance.high,
        priority: Priority.high,
        playSound: s.sound,
        enableVibration: s.vibration,
        category: cupActions ? AndroidNotificationCategory.reminder : AndroidNotificationCategory.status,
        color: const Color(0xFF2F7D5B),
        largeIcon: picture == null ? null : FilePathAndroidBitmap(picture),
        styleInformation: BigTextStyleInformation(body),
        actions: !cupActions
            ? null
            : [
                const AndroidNotificationAction('done', 'Mark done', showsUserInterface: true),
                AndroidNotificationAction('snooze', 'Snooze ${s.snoozeMinutes} min', showsUserInterface: true),
                const AndroidNotificationAction('prepare', 'How to prepare', showsUserInterface: true),
              ],
      ),
    );
  }

  Future<AndroidScheduleMode> _mode(AppState s) async =>
      s.exactReminders && (await _android?.canScheduleExactNotifications() ?? false) ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<void> _schedule(AppState s, int id, DateTime at, String title, String body, {String payload = '', bool cupActions = true, String image = ''}) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute, at.second),
      notificationDetails: _details(s, cupActions: cupActions, body: body, picture: await _picture(image)),
      androidScheduleMode: await _mode(s),
      payload: payload,
    );
  }

  /// Re-plans the coming reminders. Calls are serialised so they never overlap.
  Future<void> reschedule(AppState s) {
    _queue = _queue.then((_) => _reschedule(s)).catchError((Object e) => debugPrint('Reminder scheduling failed: $e'));
    return _queue;
  }

  Future<void> _reschedule(AppState s) async {
    if (!_ready) return;
    await _plugin.cancelAllPendingNotifications();
    var id = 100;
    // Android allows a limited number of alarms per app; the nearest ones matter most and are refreshed on every open.
    for (final r in planReminders(s, DateTime.now()).take(120)) {
      await _schedule(s, id++, r.when, r.title, r.body, payload: r.payload, cupActions: r.isCup, image: r.blend == null ? '' : s.blendImage(r.blend!));
    }
  }

  Future<void> snooze(AppState s, ReminderTap tap) async {
    if (!_ready) return;
    await _schedule(s, 20 + tap.slot, DateTime.now().add(Duration(minutes: s.snoozeMinutes)), 'Reminder: your cup is waiting 🌿', 'You asked to be reminded again.', payload: '${tap.subId}|${tap.day}|${tap.slot}');
  }

  /// Shown straight away, for example when a shipment moves.
  Future<void> showNow(AppState s, String title, String body) async {
    if (!_ready || !s.remindersOn || !s.planAlerts) return;
    await _plugin.show(id: 2, title: title, body: body, notificationDetails: _details(s, cupActions: false, body: body));
  }

  Future<void> test(AppState s, {int afterSeconds = 0, String image = ''}) async {
    if (!_ready) return;
    const title = 'Kashayam test reminder 🌿';
    final body = afterSeconds == 0 ? 'Reminders are working on this phone.' : 'This one was scheduled $afterSeconds seconds ago.';
    if (afterSeconds == 0) {
      await _plugin.show(id: 1, title: title, body: body, notificationDetails: _details(s, body: body, picture: await _picture(image)));
    } else {
      await _schedule(s, 3, DateTime.now().add(Duration(seconds: afterSeconds)), title, body, image: image);
    }
  }
}
