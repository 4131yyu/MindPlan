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
  bool _notificationPermissionRequested = false;
  bool _exactAlarmPermissionRequested = false;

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
    _initialized = true;
  }

  /// Requests notification permission only after an explicit user action.
  Future<bool> requestNotificationPermission() async {
    if (kIsWeb) return false;
    if (!_initialized) await init();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
      return await androidPlugin?.requestNotificationsPermission() ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
      return await iosPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macPlugin = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();
      return await macPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  /// Requests notification and exact-alarm access when the platform supports it.
  /// Exact alarms are optional; scheduling falls back to inexact alarms if denied.
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    if (!_initialized) await init();

    var notificationsAllowed = true;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
      if (androidPlugin != null) {
        if (!_notificationPermissionRequested) {
          _notificationPermissionRequested = true;
          notificationsAllowed =
              await androidPlugin.requestNotificationsPermission() ?? false;
        } else {
          notificationsAllowed =
              await androidPlugin.areNotificationsEnabled() ?? true;
        }
        final canScheduleExact =
            await androidPlugin.canScheduleExactNotifications() ?? false;
        if (!canScheduleExact && !_exactAlarmPermissionRequested) {
          _exactAlarmPermissionRequested = true;
          await androidPlugin.requestExactAlarmsPermission();
        }
      }
      return notificationsAllowed;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
      return await iosPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macPlugin = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();
      return await macPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  int notificationIdForTask(String taskId) {
    var hash = 0x811c9dc5 & 0x7fffffff;
    for (final unit in taskId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime deadline,
    int? reminderOffsetMinutes,
    bool enabled = true,
    bool isCompleted = false,
    bool requestPermission = false,
    String? body,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    final id = notificationIdForTask(taskId);
    await _plugin.cancel(id: id);
    if (!enabled || isCompleted || reminderOffsetMinutes == null) return;

    final reminderAt = deadline.subtract(
      Duration(minutes: reminderOffsetMinutes),
    );
    if (!reminderAt.isAfter(DateTime.now())) return;

    if (requestPermission && !await requestPermissions()) return;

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

  Future<void> cancelTaskReminder(String taskId) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    if (kIsWeb) return;
    await _plugin.cancel(id: notificationIdForTask(taskId));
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
