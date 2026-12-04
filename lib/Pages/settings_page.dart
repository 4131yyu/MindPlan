import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utility/app_settings.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/reminder_service.dart';
import '../utility/user_session.dart';
import '../utility/notification.dart';
import '../services/auth_service.dart';
import '../utility/notification.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _taskRemindersEnabled = true;
  bool _isUpdatingReminders = false;
  bool _isDeletingAccount = false;

  @override
  void initState() {
    super.initState();
    _loadReminderPreference();
  }

  Future<void> _loadReminderPreference() async {
    final preferences = await SharedPreferences.getInstance();
    final enabled =
        preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true;
    if (!preferences.containsKey(taskRemindersEnabledPreferenceKey)) {
      await preferences.setBool(taskRemindersEnabledPreferenceKey, enabled);
    }
    if (!mounted) return;
    setState(() => _taskRemindersEnabled = enabled);
  }

  Future<void> _setTaskRemindersEnabled(bool enabled) async {
    if (enabled) {
      setState(() => _isUpdatingReminders = true);
      var permissionGranted = false;
      try {
        permissionGranted =
            await ReminderService.instance.requestNotificationPermission();
      } catch (error) {
        debugPrint('Permintaan izin notifikasi gagal: $error');
      }
      if (!mounted) return;
      if (!permissionGranted) {
        setState(() {
          _taskRemindersEnabled = false;
          _isUpdatingReminders = false;
        });
        final preferences = await SharedPreferences.getInstance();
        await preferences.setBool(taskRemindersEnabledPreferenceKey, false);
        if (!mounted) return;
        NotificationHelper.showWarning(
          context: context,
          message: 'Izin notifikasi ditolak. Aktifkan izin dari pengaturan perangkat untuk memakai pengingat.',
        );
        return;
      }
    }
    setState(() {
      _taskRemindersEnabled = enabled;
      _isUpdatingReminders = true;
    });
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(taskRemindersEnabledPreferenceKey, enabled);
    await _syncTaskReminders(enabled);
    if (mounted) setState(() => _isUpdatingReminders = false);
  }

  Future<void> _syncTaskReminders(bool enabled) async {
    for (final task in currentUserTasks) {
      final minutesBefore = task.effectiveReminderMinutesBefore;
      try {
        if (!enabled || task.isDone || minutesBefore == null) {
          await ReminderService.instance.cancelTaskReminder(
            task.reminderNotificationId,
          );
        } else {
          await ReminderService.instance.scheduleTaskReminder(
            id: task.reminderNotificationId,
            title: task.title,
            deadline: task.deadline,
            reminderOffsetMinutes: minutesBefore,
          );
        }
      } catch (error) {
        debugPrint('Gagal menyinkronkan pengingat tugas: $error');
      }
    }
  }

  Future<void> _showTestNotification() async {
    try {
      await ReminderService.instance.showTestNotification();
    } catch (error) {
      debugPrint('Gagal menampilkan tes notifikasi: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = UserSession.instance.isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/icons/MindPlan_xxxhdpi.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            const Text('Pengaturan'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
        children: [
          Text(
            'Personalisasi aplikasi',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text('Atur tampilan MindPlan agar nyaman dipakai setiap hari.'),
          const SizedBox(height: 22),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: AppSettings.themeMode,
              builder:
                  (context, currentMode, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ListTile(
                        leading: Icon(Icons.palette_outlined),
                        title: Text('Tampilan'),
                        subtitle: Text('Pilih tema yang paling nyaman untukmu'),
                      ),
                      RadioGroup<ThemeMode>(
                        groupValue: currentMode,
                        onChanged: (value) {
                          if (value != null) AppSettings.setThemeMode(value);
                        },
                        child: Column(
                          children:
                              ThemeMode.values
                                  .map(
                                    (mode) => RadioListTile<ThemeMode>(
                                      value: mode,
                                      title: Text(_label(mode)),
                                      secondary: Icon(_icon(mode)),
                                    ),
                                  )
                                  .toList(),
                        ),
                      ),
                    ],
                  ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: _taskRemindersEnabled,
                  onChanged:
                      _isUpdatingReminders ? null : _setTaskRemindersEnabled,
                  secondary: Icon(
                    Icons.notifications_active_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('Aktifkan Pengingat Tugas'),
                  subtitle: const Text(
                    'Terima pengingat sebelum deadline tugas.',
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: Icon(
                    Icons.notifications_none_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  title: const Text('Tes Notifikasi'),
                  subtitle: const Text('Kirim satu notifikasi percobaan.'),
                  trailing: TextButton.icon(
                    onPressed: _showTestNotification,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Tes'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Image.asset(
                'assets/icons/play_store_512.png',
                width: 44,
                height: 44,
                fit: BoxFit.contain,
              ),
              title: const Text('Tentang MindPlan'),
              subtitle: const Text(
                'To-do list untuk mengatur tugas dan progres belajarmu.',
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Account section
          Text(
            'Akun',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text('Kelola akun dan sesi login Anda.'),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (!isLoggedIn) ...[
                  ListTile(
                    leading: const Icon(Icons.login_outlined),
                    title: const Text('Masuk / Daftar'),
                    subtitle: const Text(
                      'Masuk untuk menyimpan data dan sinkronisasi',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _navigateToLogin(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.person_add_outlined),
                    title: const Text('Buat Akun Baru'),
                    subtitle: const Text('Daftar untuk akses penuh fitur'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _navigateToRegister(context),
                  ),
                ] else ...[
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text(
                        UserSession.instance.currentFullName.isNotEmpty
                            ? UserSession.instance.currentFullName[0]
                                .toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          color: Color(0xFFCFD5DF),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      UserSession.instance.currentFullName.isNotEmpty
                          ? UserSession.instance.currentFullName
                          : 'Pengguna',
                    ),
                    subtitle: Text(
                      [
                        if (UserSession.instance.currentUsername.isNotEmpty)
                          '@${UserSession.instance.currentUsername}',
                        if (UserSession.instance.profession.isNotEmpty)
                          UserSession.instance.profession,
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showProfileDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Color(0xFFB96C72)),
                    title: const Text(
                      'Keluar',
                      style: TextStyle(color: Color(0xFFB96C72)),
                    ),
                    subtitle: const Text('Keluar dari akun Anda'),
                    onTap: () => _showLogoutConfirmation(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFB85C62)),
                    title: const Text('Hapus Akun Permanen', style: TextStyle(color: Color(0xFFB85C62))),
                    subtitle: const Text('Hapus akun dan seluruh data secara permanen'),
                    enabled: !_isDeletingAccount,
                    onTap: _isDeletingAccount ? null : _showDeleteAccountConfirmation,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.pushNamed(context, '/login');
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.pushNamed(context, '/register');
  }

  void _showProfileDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Profil Pengguna'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama: ${UserSession.instance.currentFullName}'),
                const SizedBox(height: 8),
                Text('Username: @${UserSession.instance.currentUsername}'),
                const SizedBox(height: 8),
                Text(
                  'Email: ${UserSession.instance.currentEmail.isNotEmpty ? UserSession.instance.currentEmail : 'Belum diatur'}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Peran / Profesi: ${UserSession.instance.profession.isNotEmpty ? UserSession.instance.profession : 'Belum diatur'}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Bio: ${UserSession.instance.currentBio.isNotEmpty ? UserSession.instance.currentBio : 'Belum diatur'}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Lokasi: ${UserSession.instance.currentLocation.isNotEmpty ? UserSession.instance.currentLocation : 'Belum diatur'}',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Konfirmasi Keluar'),
            content: const Text('Apakah Anda yakin ingin keluar dari akun?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB96C72),
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  await _performLogout(context);
                },
                child: const Text('Keluar'),
              ),
            ],
          ),
    );
  }

  Future<void> _performLogout(BuildContext context) async {
    await UserSession.instance.logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Future<void> _showDeleteAccountConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus akun secara permanen?'),
        content: const Text('Semua tugas, kategori, dan data akun akan dihapus. Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB85C62)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus permanen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isDeletingAccount = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await AuthService().deleteAccount();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      setState(() => _isDeletingAccount = false);
      NotificationHelper.showError(
        context: context,
        message: AuthService.messageFor(error),
      );
    }
  }

  String _label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Ikuti sistem',
    ThemeMode.light => 'Mode terang',
    ThemeMode.dark => 'Mode gelap',
  };

  IconData _icon(ThemeMode mode) => switch (mode) {
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
  };
}
