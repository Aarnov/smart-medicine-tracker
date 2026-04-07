import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/medication.dart';

// 🚨 BACKGROUND ISOLATE ENTRY POINT 🚨
// This MUST remain outside of any class so Android can run it while the app is asleep.
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationAction(
  NotificationResponse response,
) async {
  debugPrint('👉 Action Button Tapped: ${response.actionId}');
  final medId = response.payload; // The medication ID we passed

  if (response.actionId == 'action_taken') {
    debugPrint('✅ "Taken" pressed for Med ID: $medId');
    // 🛑 IMPORTANT: You cannot use Riverpod 'ref' here!
    // To actually reduce the inventory, you must open your Hive box directly:
    // e.g., final box = await Hive.openBox<Medication>('medications');
    // final med = box.get(medId);
    // med.inventoryCount--;
    // box.put(medId, med);
  } else if (response.actionId == 'action_snooze') {
    debugPrint(
      '💤 "Snooze" pressed. Rescheduling in 15 mins for Med ID: $medId',
    );

    // Background isolates start fresh, so we MUST re-initialize the timezone
    tz.initializeTimeZones();
    try {
      final String tzName =
          (await FlutterTimezone.getLocalTimezone()) as String;
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (e) {
      debugPrint('Snooze Timezone Error: $e');
    }

    // Calculate 15 minutes from exactly right now
    final snoozeTime = tz.TZDateTime.now(
      tz.local,
    ).add(const Duration(minutes: 15));

    // Create a fresh instance of the notification plugin
    final fln = FlutterLocalNotificationsPlugin();

    // Schedule the snooze (Using a unique ID so it doesn't overwrite tomorrow's main alarm)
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
          color: Color(0xFF0D9488),
          icon: '@mipmap/ic_launcher',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: medId, // Pass the ID along again in case they snooze TWICE!
    );
  }
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Initialize Timezones
      tz.initializeTimeZones();

      // 2. Safely fetch the timezone using the exact syntax your compiler likes
      String localTimezoneName = 'Asia/Kolkata';
      try {
        localTimezoneName =
            (await FlutterTimezone.getLocalTimezone()) as String;
      } catch (e) {
        debugPrint(
          'NotificationService: Could not fetch timezone, defaulting to fallback: $e',
        );
      }

      // 3. Set the location
      tz.setLocalLocation(tz.getLocation(localTimezoneName));

      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
      }

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      // Initialize with foreground and background listeners
      await _notifications.initialize(
        settings: settings, // Positional argument as required by v20+
        onDidReceiveNotificationResponse:
            onBackgroundNotificationAction, // App is open
        onDidReceiveBackgroundNotificationResponse:
            onBackgroundNotificationAction, // App is closed
      );

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService Initialization Failed: $e');
    }
  }

  static Future<void> scheduleMedication(Medication med) async {
    if (!_initialized) await initialize();

    // Cancel existing to prevent duplicates
    await cancelMedication(med.id);

    for (int i = 0; i < med.scheduledTimes.length; i++) {
      final time = med.scheduledTimes[i];
      final int notificationId = med.id.hashCode + i;

      try {
        final scheduledDate = _nextInstanceOfTime(time);

        await _notifications.zonedSchedule(
          id: notificationId,
          title: 'Time for ${med.name}',
          body:
              'Take your ${med.type.name}. Current stock: ${med.inventoryCount}',
          scheduledDate: scheduledDate,
          payload:
              med.id, // 👇 CRITICAL: Pass the ID to the background function
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'med_tracker_v7',
              'Urgent Medication Reminders',
              channelDescription: 'Critical alarms for taking your medication',
              importance: Importance.max,
              priority: Priority.high,
              category: AndroidNotificationCategory.alarm,
              fullScreenIntent: true,
              color: Color(0xFF0D9488),
              icon: '@mipmap/ic_launcher',
              audioAttributesUsage: AudioAttributesUsage.alarm,
              // 👇 ACTION BUTTONS 👇
              actions: <AndroidNotificationAction>[
                AndroidNotificationAction(
                  'action_taken',
                  'Take Now',
                  showsUserInterface: false, // Keeps them on the lock screen
                  cancelNotification: true, // Swipes the notification away
                ),
                AndroidNotificationAction(
                  'action_snooze',
                  'Remind in 15 mins',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
              ],
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.alarmClock,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        debugPrint('NotificationService Scheduling Error for ${med.name}: $e');
      }
    }
  }

  static Future<void> scheduleAll(List<Medication> medications) async {
    for (final med in medications) {
      await scheduleMedication(med);
    }
  }

  static Future<void> cancelMedication(String medId) async {
    for (int i = 0; i < 10; i++) {
      await _notifications.cancel(id: medId.hashCode + i);
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
