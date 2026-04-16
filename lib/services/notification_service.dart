import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/medication.dart';

@pragma('vm:entry-point')
Future<void> onBackgroundNotificationAction(NotificationResponse response) async {
  final medId = response.payload;

  if (response.actionId == 'action_snooze' && medId != null) {
    try {
      tz.initializeTimeZones();
      final String tzName = (await FlutterTimezone.getLocalTimezone()) as String;
      tz.setLocalLocation(tz.getLocation(tzName));

      final snoozeTime = tz.TZDateTime.now(tz.local).add(const Duration(minutes: 15));
      final fln = FlutterLocalNotificationsPlugin();
      final snoozeId = (medId.hashCode) + 9999;

      await fln.zonedSchedule(
        id: snoozeId,
        title: 'Snoozed: Medication Reminder',
        body: 'It has been 15 minutes! Time to take your medication.',
        scheduledDate: snoozeTime,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'med_tracker_v7',
            'Urgent Medication Reminders',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            fullScreenIntent: true,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: null,
        payload: medId,
      );
    } catch (e) {
      debugPrint('❌ Snooze Error: $e');
    }
  }
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    String localTimezoneName = 'Asia/Kolkata';
    try {
      localTimezoneName = (await FlutterTimezone.getLocalTimezone()) as String;
    } catch (_) {}

    tz.setLocalLocation(tz.getLocation(localTimezoneName));

    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: onBackgroundNotificationAction,
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotificationAction,
    );

    _initialized = true;
  }

  static Future<void> scheduleMedication(Medication med) async {
    if (!_initialized) await initialize();
    await cancelMedication(med.id);

    if (med.frequencyType == FrequencyType.asNeeded) return;

    int uniqueIdCounter = 0;

    if (med.frequencyType == FrequencyType.dateRange && med.startDate != null && med.endDate != null) {
      DateTime currentDate = med.startDate!;
      while (currentDate.isBefore(med.endDate!) || currentDate.isAtSameMomentAs(med.endDate!)) {
        for (final time in med.scheduledTimes) {
          final scheduledDate = tz.TZDateTime(
            tz.local, currentDate.year, currentDate.month, currentDate.day, time.hour, time.minute
          );
          if (scheduledDate.isAfter(tz.TZDateTime.now(tz.local))) {
            final id = med.id.hashCode + uniqueIdCounter++;
            await _scheduleNotification(id, med, scheduledDate, null); 
          }
        }
        currentDate = currentDate.add(const Duration(days: 1)); 
      }
    } 
    else {
      for (final time in med.scheduledTimes) {
        if (med.frequencyType == FrequencyType.daily) {
          final id = med.id.hashCode + uniqueIdCounter++;
          final scheduledDate = _nextInstanceOfTime(time);
          await _scheduleNotification(id, med, scheduledDate, DateTimeComponents.time);
        } 
        else if (med.frequencyType == FrequencyType.specificDays) {
          for (final day in med.specificDays) {
            final id = med.id.hashCode + uniqueIdCounter++;
            final scheduledDate = _nextInstanceOfDayAndTime(day, time);
            await _scheduleNotification(id, med, scheduledDate, DateTimeComponents.dayOfWeekAndTime);
          }
        }
      }
    }
  }

  static Future<void> _scheduleNotification(int id, Medication med, tz.TZDateTime scheduledDate, DateTimeComponents? matchLogic) async {
    await _notifications.zonedSchedule(
      id: id,
      title: 'Time for ${med.name}',
      body: 'Take your ${med.type.name}. Current stock: ${med.inventoryCount}',
      scheduledDate: scheduledDate,
      payload: med.id,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'med_tracker_v7',
          'Urgent Medication Reminders',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          icon: '@mipmap/ic_launcher',
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction('action_open', 'Take Now', showsUserInterface: true, cancelNotification: true),
            AndroidNotificationAction('action_snooze', 'Remind in 15 mins', showsUserInterface: false, cancelNotification: true),
          ],
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: matchLogic, 
    );
  }

  static Future<void> scheduleAll(List<Medication> meds) async {
    for (final m in meds) {
      await scheduleMedication(m);
    }
  }

  static Future<void> cancelMedication(String medId) async {
    for (int i = 0; i < 500; i++) {
      await _notifications.cancel(id:medId.hashCode + i);
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    return scheduled;
  }

  static tz.TZDateTime _nextInstanceOfDayAndTime(int day, TimeOfDay time) {
    tz.TZDateTime scheduledDate = _nextInstanceOfTime(time);
    while (scheduledDate.weekday != day) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}