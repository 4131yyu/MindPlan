import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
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
      linux: LinuxInitializationSettings(
        defaultActionName: 'Buka notifikasi',
      ),
      windows: WindowsInitializationSettings(
        appName: 'MindPlan',
        appUserModelId: 'com.example.project_application_uas',
        guid: 'c6097d20-4051-4f89-98e0-59e4b5d0a1c1',
      ),
    );

    await _plugin.initialize(settings: settings);

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();
    }

    _initialized = true;
  }

  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required DateTime deadline,
    int? reminderOffsetMinutes,
    String? body,
  }) async {
    if (kIsWeb || reminderOffsetMinutes == null) return;
    if (!_initialized) await init();
    if (kIsWeb) return;

    final reminderAt = deadline.subtract(
      Duration(minutes: reminderOffsetMinutes),
    );
    if (!reminderAt.isAfter(DateTime.now())) return;

    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await androidPlugin?.canScheduleExactNotifications() ?? false) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'task_reminders',
        'Pengingat tugas',
        channelDescription: 'Pengingat untuk tugas yang mendekati deadline.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body ?? 'Deadline tugas akan segera tiba.',
      scheduledDate: timezone.TZDateTime.from(reminderAt, timezone.local),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      payload: id.toString(),
    );
  }

  Future<void> cancelTaskReminder(int id) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    if (kIsWeb) return;
    await _plugin.cancel(id: id);
  }

  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    if (kIsWeb) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'task_reminders',
        'Pengingat tugas',
        channelDescription: 'Pengingat untuk tugas yang mendekati deadline.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      id: 0,
      title: 'MindPlan',
      body: 'Pengingat lokal berhasil dijalankan.',
      notificationDetails: details,
    );
  }
}
