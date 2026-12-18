import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utility/app_settings.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/reminder_service.dart';
import '../utility/user_session.dart';
import '../utility/notification.dart';
import '../utility/app_theme.dart';
import '../services/auth_service.dart';
import '../utility/themed_surface.dart';
import '../utility/page_header.dart';
import '../utility/squash_toggle.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _taskRemindersEnabled = true;
  bool _isUpdatingReminders = false;
  bool _isDeletingAccount = false;

  Future<void> _openDeveloperLink(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        NotificationHelper.showError(
          context: context,
          message: 'Tautan tidak dapat dibuka.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Tautan tidak dapat dibuka.',
      );
    }
  }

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
        permissionGranted = await ReminderService.instance.requestPermissions(
          context: context,
          userInitiated: true,
        );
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
          message:
              'Izin notifikasi ditolak. Aktifkan izin dari pengaturan perangkat untuk memakai pengingat.',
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
    await _syncTaskReminders();
    if (mounted) setState(() => _isUpdatingReminders = false);
  }

  Future<void> _selectColorPalette(AppColorPalette palette) async {
    try {
      await AppTheme.setColorPalette(palette);
    } catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Warna aksen gagal disimpan. Coba lagi.',
      );
      debugPrint('Gagal menyimpan palet warna: $error');
    }
  }

  Future<void> _selectUiStyle(AppUiStyle style) async {
    try {
      await AppTheme.setUiStyle(style);
    } catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Gaya tampilan gagal disimpan. Coba lagi.',
      );
      debugPrint('Gagal menyimpan gaya tampilan: $error');
    }
  }

  Future<void> _syncTaskReminders() async {
    try {
      await ReminderService.instance.rescheduleTasks(currentUserTasks);
    } catch (error) {
      debugPrint('Gagal menyinkronkan pengingat tugas: $error');
    }
  }

  Future<void> _openBatteryOptimizationSettings() async {
    try {
      await ReminderService.instance.openBatteryOptimizationSettings();
    } catch (_) {
      if (!mounted) return;
      NotificationHelper.showWarning(
        context: context,
        message:
            'Pengaturan optimasi baterai tidak dapat dibuka di perangkat ini.',
      );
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
    final scheme = Theme.of(context).colorScheme;

    return ThemedScaffoldBackground(
      child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const MindPlanPageHeader(title: 'Pengaturan'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            children: [
              Text(
                'Personalisasi aplikasi',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Atur tampilan MindPlan agar nyaman dipakai setiap hari.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 22),
              ThemedCard(
                padding: EdgeInsets.zero,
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
                            subtitle: Text(
                              'Pilih tema yang paling nyaman untukmu',
                            ),
                          ),
                          RadioGroup<ThemeMode>(
                            groupValue: currentMode,
                            onChanged: (value) {
                              if (value != null) {
                                AppSettings.setThemeMode(value);
                              }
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
              const SizedBox(height: 12),
              ThemedCard(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ListTile(
                      leading: Icon(Icons.color_lens_outlined),
                      title: Text('Warna Aksen'),
                      subtitle: Text('Pilih palet warna MindPlan.'),
                    ),
                    ValueListenableBuilder<AppColorPalette>(
                      valueListenable: AppTheme.colorPalette,
                      builder:
                          (context, palette, _) => LayoutBuilder(
                            builder: (context, constraints) {
                              final width = (constraints.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children:
                                    AppColorPalette.values.map((value) {
                                      return SizedBox(
                                        width: width,
                                        child: _PaletteChoice(
                                          palette: value,
                                          selected: palette == value,
                                          onTap:
                                              () => _selectColorPalette(value),
                                        ),
                                      );
                                    }).toList(),
                              );
                            },
                          ),
                    ),
                    const SizedBox(height: 24),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.dashboard_customize_outlined),
                      title: Text('Gaya Tampilan UI'),
                      subtitle: Text('Pilih bentuk permukaan dan kartu.'),
                    ),
                    ValueListenableBuilder<AppUiStyle>(
                      valueListenable: AppTheme.uiStyle,
                      builder:
                          (context, style, _) => LayoutBuilder(
                            builder: (context, constraints) {
                              final width = (constraints.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children:
                                    AppUiStyle.values.map((value) {
                                      return SizedBox(
                                        width: width,
                                        child: _StyleChoice(
                                          style: value,
                                          selected: style == value,
                                          onTap: () => _selectUiStyle(value),
                                        ),
                                      );
                                    }).toList(),
                              );
                            },
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ThemedCard(
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.notifications_active_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: const Text('Aktifkan Pengingat Tugas'),
                      subtitle: const Text(
                        'Terima pengingat sebelum deadline tugas.',
                      ),
                      trailing: SquashToggle(
                        semanticLabel: 'Aktifkan Pengingat Tugas',
                        value: _taskRemindersEnabled,
                        onChanged:
                            _isUpdatingReminders
                                ? null
                                : _setTaskRemindersEnabled,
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
                    if (Theme.of(context).platform ==
                        TargetPlatform.android) ...[
                      Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      ListTile(
                        leading: Icon(
                          Icons.battery_saver_outlined,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        title: const Text('Optimasi Baterai'),
                        subtitle: const Text(
                          'Bantu MindPlan mengirim pengingat tepat waktu saat hemat daya.',
                        ),
                        trailing: const Icon(Icons.open_in_new_rounded),
                        onTap: _openBatteryOptimizationSettings,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ThemedCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/icons/play_store_512.png',
                            width: 52,
                            height: 52,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                'MindPlan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: .14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    'v1.0.1',
                                    style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Asisten manajemen tugas dan jadwal harian untuk membantu '
                      'mencatat, memprioritaskan, dan menyelesaikan target tepat '
                      'waktu dengan sinkronisasi cloud & pengingat otomatis.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(
                      height: 1,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: .14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.code_rounded,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dikembangkan oleh \nMuhammad Abiyyu Salam',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Flutter & Mobile App Developer',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(
                                  color:
                                      Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.code_rounded, size: 17),
                          label: const Text('GitHub'),
                          onPressed:
                              () => _openDeveloperLink(
                                Uri.parse('https://github.com/4131yyu'),
                              ),
                        ),
                        // ActionChip(
                        //   avatar: const Icon(Icons.work_outline_rounded, size: 17),
                        //   label: const Text('LinkedIn / Portofolio'),
                        //   onPressed: () => _openDeveloperLink(
                        //     Uri.parse('https://linkedin.com/in/username-kamu'),
                        //   ),
                        // ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Account section
              Text(
                'Akun',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text('Kelola akun dan sesi login Anda.'),
              const SizedBox(height: 16),
              ThemedCard(
                padding: EdgeInsets.zero,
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
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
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
                        leading: const Icon(
                          Icons.logout,
                          color: Color(0xFFB96C72),
                        ),
                        title: const Text(
                          'Keluar',
                          style: TextStyle(color: Color(0xFFB96C72)),
                        ),
                        subtitle: const Text('Keluar dari akun Anda'),
                        onTap: () => _showLogoutConfirmation(context),
                      ),
                      const Divider(height: 1),
                      _HoldToDeleteAccountTile(
                        enabled: !_isDeletingAccount,
                        onConfirmed: _showDeleteAccountConfirmation,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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
          (context) => ThemedAlertDialog(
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
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ThemedCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.logout_rounded, color: scheme.error),
                ),
                const SizedBox(height: 16),
                Text(
                  'Keluar dari akun?',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Kamu perlu masuk kembali untuk mengakses akun MindPlan.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: () async {
                        Navigator.pop(dialogContext);
                        await _performLogout(context);
                      },
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _performLogout(BuildContext context) async {
    final navigator = Navigator.of(context);
    await AuthService().signOut();
    if (!context.mounted) return;
    navigator.pushNamedAndRemoveUntil('/get-started', (route) => false);
  }

  Future<void> _showDeleteAccountConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => ThemedAlertDialog(
            title: const Text('Hapus akun secara permanen?'),
            content: const Text(
              'Semua tugas, kategori, dan data akun akan dihapus. Tindakan ini tidak dapat dibatalkan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB85C62),
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Hapus permanen'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    final authUser = FirebaseAuth.instance.currentUser;
    final providerIds =
        authUser?.providerData.map((provider) => provider.providerId).toSet() ??
        const <String>{};
    final needsPassword =
        !providerIds.contains(GoogleAuthProvider.PROVIDER_ID) &&
        providerIds.contains(EmailAuthProvider.PROVIDER_ID);
    final password =
        needsPassword ? await _promptAccountDeletionPassword() : null;
    if (needsPassword && password == null) return;
    if (!mounted) return;

    setState(() => _isDeletingAccount = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await AuthService().deleteAccount(password: password);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      NotificationHelper.showSuccess(
        context: context,
        title: 'Akun berhasil dihapus',
        message: 'Akun dan data MindPlan telah dihapus permanen.',
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/get-started',
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      setState(() => _isDeletingAccount = false);
      if (error is AccountDeletionCanceledException) {
        NotificationHelper.showInfo(context: context, message: error.message);
      } else {
        NotificationHelper.showError(
          context: context,
          message: AuthService.messageFor(error),
        );
      }
    }
  }

  Future<String?> _promptAccountDeletionPassword() async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => ThemedAlertDialog(
            title: const Text('Konfirmasi password'),
            content: TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Password akun',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) => Navigator.pop(dialogContext, value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, controller.text),
                child: const Text('Lanjutkan'),
              ),
            ],
          ),
    );
    controller.dispose();
    if (password == null || password.isNotEmpty) return password;
    if (mounted) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Password tidak boleh kosong.',
      );
    }
    return null;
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

class _HoldToDeleteAccountTile extends StatefulWidget {
  const _HoldToDeleteAccountTile({
    required this.enabled,
    required this.onConfirmed,
  });

  final bool enabled;
  final VoidCallback onConfirmed;

  @override
  State<_HoldToDeleteAccountTile> createState() =>
      _HoldToDeleteAccountTileState();
}

class _HoldToDeleteAccountTileState extends State<_HoldToDeleteAccountTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _holdController;
  bool _isHolding = false;
  int? _activePointer;
  Offset? _pointerStart;

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..addStatusListener(_handleHoldStatus);
  }

  void _handleHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_isHolding || !mounted) return;
    setState(() => _isHolding = false);
    widget.onConfirmed();
    _holdController.reverse();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!widget.enabled || _activePointer != null) return;
    _activePointer = event.pointer;
    _pointerStart = event.position;
    setState(() => _isHolding = true);
    _holdController.forward(from: 0);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer || _pointerStart == null) return;
    if ((event.position - _pointerStart!).distance > 12) {
      _finishHold();
    }
  }

  void _handlePointerUp(PointerEvent event) {
    if (event.pointer == _activePointer) _finishHold();
  }

  void _finishHold() {
    _activePointer = null;
    _pointerStart = null;
    if (_isHolding) setState(() => _isHolding = false);
    if (_holdController.status != AnimationStatus.completed &&
        _holdController.status != AnimationStatus.dismissed) {
      _holdController.reverse();
    }
  }

  @override
  void dispose() {
    _holdController.removeStatusListener(_handleHoldStatus);
    _holdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Listener(
      onPointerDown: widget.enabled ? _handlePointerDown : null,
      onPointerMove: widget.enabled ? _handlePointerMove : null,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerUp,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _holdController,
                builder: (context, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _holdController.value,
                  child: Container(color: Colors.red.withValues(alpha: .28)),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 3,
              child: AnimatedBuilder(
                animation: _holdController,
                builder: (context, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _holdController.value,
                  child: Container(color: Colors.redAccent),
                ),
              ),
            ),
            ListTile(
              tileColor: Colors.transparent,
              leading: Icon(
                Icons.delete_forever_outlined,
                color: scheme.error,
              ),
              title: Text(
                'Hapus Akun Permanen',
                style: TextStyle(color: scheme.error),
              ),
              subtitle: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Text(
                  _isHolding
                      ? 'Tahan terus untuk menghapus permanen...'
                      : 'Hapus akun dan seluruh data secara permanen',
                  key: ValueKey(_isHolding),
                ),
              ),
              enabled: widget.enabled,
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteChoice extends StatelessWidget {
  const _PaletteChoice({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppColorPalette palette;
  final bool selected;
  final VoidCallback onTap;

  List<Color> get _swatches => switch (palette) {
    AppColorPalette.classicDefault => const [
      Color(0xFF4A6FA5),
      Color(0xFF6C91C2),
      Color(0xFFF4F5F7),
    ],
    AppColorPalette.lagoon => const [
      Color(0xFF0077B6),
      Color(0xFF00B4D8),
      Color(0xFF03045E),
      Color(0xFFCAF0F8),
    ],
    AppColorPalette.emeraldMint => const [
      Color(0xFF059669),
      Color(0xFF10B981),
      Color(0xFFD1FAE5),
    ],
    AppColorPalette.lavenderDusk => const [
      Color(0xFF6D28D9),
      Color(0xFF8B5CF6),
      Color(0xFFEDE9FE),
    ],
  };

  String get _label => switch (palette) {
    AppColorPalette.classicDefault => 'Default (Klasik)',
    AppColorPalette.lagoon => 'Lagoon',
    AppColorPalette.emeraldMint => 'Emerald Mint',
    AppColorPalette.lavenderDusk => 'Lavender Dusk',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: _label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                selected
                    ? scheme.primary.withValues(alpha: .08)
                    : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 18,
                    color: selected ? scheme.primary : scheme.outlineVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children:
                    _swatches
                        .map(
                          (color) => Container(
                            width: 20,
                            height: 20,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scheme.outlineVariant.withValues(
                                  alpha: .7,
                                ),
                                width: 1,
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StyleChoice extends StatelessWidget {
  const _StyleChoice({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final AppUiStyle style;
  final bool selected;
  final VoidCallback onTap;

  String get _label => switch (style) {
    AppUiStyle.minimalist => 'Minimalis Modern (Default)',
    AppUiStyle.glassmorphism => 'Glassmorphism',
    AppUiStyle.softElevated => 'Soft Elevated',
  };

  IconData get _icon => switch (style) {
    AppUiStyle.minimalist => Icons.crop_square_rounded,
    AppUiStyle.glassmorphism => Icons.blur_on_rounded,
    AppUiStyle.softElevated => Icons.layers_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isGlass = style == AppUiStyle.glassmorphism;
    final isElevated = style == AppUiStyle.softElevated;
    return Semantics(
      button: true,
      selected: selected,
      label: _label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                selected
                    ? scheme.primary.withValues(alpha: .08)
                    : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_icon, size: 18, color: scheme.primary),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 18,
                    color: selected ? scheme.primary : scheme.outlineVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 34,
                width: double.infinity,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color:
                      isGlass
                          ? scheme.primary.withValues(alpha: .12)
                          : scheme.surface,
                  borderRadius: BorderRadius.circular(isGlass ? 20 : 16),
                  border:
                      isElevated
                          ? null
                          : Border.all(
                            color: scheme.outlineVariant.withValues(alpha: .8),
                            width: 1,
                          ),
                  boxShadow:
                      isElevated
                          ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .10),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                          : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: scheme.onSurfaceVariant.withValues(alpha: .25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
