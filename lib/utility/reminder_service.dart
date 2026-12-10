import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'task_model.dart';
import 'themed_surface.dart';

class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void> _rescheduleQueue = Future<void>.value();
  static const _notificationPromptedKey = 'mindplan.notifications.prompted.v1';
  static const _exactAlarmPromptDismissedKey =
      'mindplan.exact_alarm.prompt_dismissed.v1';
  static const _taskPayloadPrefix = 'mindplan-task:';
  static const _systemSettingsChannel = MethodChannel(
    'com.mindplan.app/system_settings',
  );

  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    timezone_data.initializeTimeZones();
    try {
      final localTimezone = await FlutterTimezone.getLocalTimezone();
      timezone.setLocalLocation(timezone.getLocation(localTimezone.identifier));
    } catch (error) {
      debugPrint(
        'Zona waktu perangkat tidak tersedia, memakai Asia/Jakarta: $error',
      );
      timezone.setLocalLocation(timezone.getLocation('Asia/Jakarta'));
    }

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
      linux: LinuxInitializationSettings(defaultActionName: 'Buka notifikasi'),
      windows: WindowsInitializationSettings(
        appName: 'MindPlan',
        appUserModelId: 'com.example.project_application_uas',
        guid: 'c6097d20-4051-4f89-98e0-59e4b5d0a1c1',
      ),
    );

    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  /// Requests notification access and explains exact-alarm access once.
  Future<bool> requestPermissions({
    BuildContext? context,
    bool userInitiated = false,
  }) async {
    if (kIsWeb) return false;
    if (!_initialized) await init();

    var notificationsAllowed = true;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      if (androidPlugin != null) {
        final preferences = await SharedPreferences.getInstance();
        notificationsAllowed =
            await androidPlugin.areNotificationsEnabled() ?? true;
        final wasPrompted =
            preferences.getBool(_notificationPromptedKey) ?? false;
        if (!notificationsAllowed && (!wasPrompted || userInitiated)) {
          await preferences.setBool(_notificationPromptedKey, true);
          notificationsAllowed =
              await androidPlugin.requestNotificationsPermission() ?? false;
        }
        final canScheduleExact =
            await androidPlugin.canScheduleExactNotifications() ?? false;
        if (notificationsAllowed &&
            !canScheduleExact &&
            context != null &&
            context.mounted) {
          final dismissed =
              preferences.getBool(_exactAlarmPromptDismissedKey) ?? false;
          if (!dismissed || userInitiated) {
            final openSettings = await _showExactAlarmExplanation(context);
            if (openSettings == true) {
              await androidPlugin.requestExactAlarmsPermission();
              final allowed =
                  await androidPlugin.canScheduleExactNotifications() ?? false;
              if (!allowed) {
                await preferences.setBool(_exactAlarmPromptDismissedKey, true);
              }
            } else {
              await preferences.setBool(_exactAlarmPromptDismissedKey, true);
            }
          }
        }
      }
      return notificationsAllowed;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin =
          _plugin
              .resolvePlatformSpecificImplementation<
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
      final macPlugin =
          _plugin
              .resolvePlatformSpecificImplementation<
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

  Future<bool?> _showExactAlarmExplanation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => ThemedAlertDialog(
            title: const Text('Izinkan pengingat tepat waktu?'),
            content: const Text(
              'Akses alarm tepat membantu pengingat deadline tetap akurat saat mode hemat daya aktif. Kamu bisa mengaturnya sekarang atau nanti.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Nanti'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Buka Pengaturan'),
              ),
            ],
          ),
    );
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _systemSettingsChannel.invokeMethod<void>(
        'openBatteryOptimizationSettings',
      );
    } on PlatformException catch (error) {
      debugPrint('Pengaturan optimasi baterai tidak dapat dibuka: $error');
      rethrow;
    }
  }

  Future<void> rescheduleTasks(Iterable<Task> tasks) async {
    if (kIsWeb) return;
    final snapshot = List<Task>.of(tasks);
    _rescheduleQueue = _rescheduleQueue
        .catchError((Object _) {})
        .then((_) => _rescheduleTaskSnapshot(snapshot));
    try {
      await _rescheduleQueue;
    } catch (error) {
      debugPrint('Gagal menjadwalkan ulang pengingat: $error');
    }
  }

  Future<void> _rescheduleTaskSnapshot(List<Task> tasks) async {
    if (!_initialized) await init();
    final preferences = await SharedPreferences.getInstance();
    final enabled =
        preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true;
    final pending = await _plugin.pendingNotificationRequests();
    for (final notification in pending) {
      // This plugin is reserved for task reminders; cancel legacy payloads too.
      await _plugin.cancel(id: notification.id);
    }
    for (final task in tasks) {
      final reminderAt = task.effectiveReminderAt;
      if (task.isDone ||
          reminderAt == null ||
          !reminderAt.isAfter(DateTime.now())) {
        continue;
      }
      await scheduleTaskReminder(
        taskId: task.id,
        title: task.title,
        deadline: task.deadline,
        reminderAt: reminderAt,
        reminderOffsetMinutes: task.effectiveReminderMinutesBefore,
        enabled: enabled,
        isCompleted: task.isDone,
      );
    }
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
    DateTime? reminderAt,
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
    if (!enabled || isCompleted) return;

    final scheduledAt =
        reminderOffsetMinutes != null
            ? deadline.subtract(Duration(minutes: reminderOffsetMinutes))
            : reminderAt;
    if (scheduledAt == null || !scheduledAt.isAfter(DateTime.now())) return;

    if (requestPermission && !await requestPermissions()) return;

    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin =
          _plugin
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
      scheduledDate: timezone.TZDateTime.from(scheduledAt, timezone.local),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      payload: '$_taskPayloadPrefix$taskId',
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
