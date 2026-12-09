import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:project_application_uas/utility/notification.dart';
import '../utility/task_data.dart';
import '../utility/user_session.dart';
import '../utility/user_data.dart';
import '../utility/themed_surface.dart';
import '../utility/category_data.dart';
import 'category_page.dart';
import 'settings_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utility/image_picker_helper.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with TickerProviderStateMixin {
  // Data profil yang akan diambil dari session
  String userName = "";
  String userHandle = "";
  String userBio = "";
  String userEmail = "";
  String userProfession = "";
  Map<String, int> _profileTaskStats = const {};
  String joinDate = "";
  String userLocation = "";
  bool _accountEmailVerified = false;
  bool _supportsPasswordProvider = false;

  // Animation controllers
  late AnimationController _fadeAnimationController;
  late AnimationController _slideAnimationController;
  late AnimationController _scaleAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  // Variabel untuk menyimpan foto profil
  Uint8List? _profileImage;

  // Controllers untuk form edit
  late TextEditingController _nameController;
  late TextEditingController _handleController;
  late TextEditingController _bioController;
  late TextEditingController _emailController;
  late TextEditingController _professionController;
  late TextEditingController _locationController;

  // Focus nodes untuk navigasi antar field
  late FocusNode _nameFocus;
  late FocusNode _handleFocus;
  late FocusNode _bioFocus;
  late FocusNode _emailFocus;
  late FocusNode _locationFocus;

  // Daftar kota/lokasi yang tersedia

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUserData();
    _initializeControllers();
    _initializeFocusNodes();
    _startAnimations();
    taskDataRevision.addListener(_refreshProductivityStats);
  }

  void _refreshProductivityStats() {
    if (!mounted) return;
    setState(() => _profileTaskStats = getTaskStatistics());
  }

  void _initializeAnimations() {
    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _slideAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fadeAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideAnimationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _scaleAnimationController,
        curve: Curves.elasticOut,
      ),
    );
  }

  void _startAnimations() {
    Future.delayed(const Duration(milliseconds: 100), () {
      _fadeAnimationController.forward();
    });

    Future.delayed(const Duration(milliseconds: 200), () {
      _slideAnimationController.forward();
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      _scaleAnimationController.forward();
    });
  }

  void _loadUserData() {
    final session = UserSession.instance;
    userName =
        session.currentFullName.isNotEmpty ? session.currentFullName : "User";
    userHandle =
        session.currentHandle.isNotEmpty
            ? session.currentHandle
            : "@${session.currentUsername}";
    userBio = session.currentBio.isNotEmpty ? session.currentBio : "";
    userEmail =
        session.currentEmail.isNotEmpty
            ? session.currentEmail
            : "${session.currentUsername}@gmail.com";
    final authUser = FirebaseAuth.instance.currentUser;
    _accountEmailVerified = authUser?.emailVerified ?? false;
    _supportsPasswordProvider = authUser?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ?? false;
    userLocation =
        session.currentLocation.isNotEmpty ? session.currentLocation : "";
    userProfession = session.profession;
    _profileTaskStats = getTaskStatistics();

    // Sinkronisasi tanggal bergabung dengan tanggal login pertama
    if (session.firstLoginDate.isNotEmpty) {
      joinDate = session.firstLoginDate;
    } else {
      // Jika belum ada, set tanggal hari ini sebagai tanggal bergabung
      final now = DateTime.now();
      joinDate = "${now.day} ${_getMonthName(now.month)} ${now.year}";
      session.setFirstLoginDate(joinDate);
    }
  }

  String _getMonthName(int month) {
    const months = [
      '',
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return months[month];
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: userName);
    _handleController = TextEditingController(text: userHandle);
    _bioController = TextEditingController(text: userBio);
    _emailController = TextEditingController(text: userEmail);
    _professionController = TextEditingController(text: userProfession);
    _locationController = TextEditingController(text: userLocation);
  }

  void _initializeFocusNodes() {
    _nameFocus = FocusNode();
    _handleFocus = FocusNode();
    _bioFocus = FocusNode();
    _emailFocus = FocusNode();
    _locationFocus = FocusNode();
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_refreshProductivityStats);
    _fadeAnimationController.dispose();
    _slideAnimationController.dispose();
    _scaleAnimationController.dispose();

    _nameController.dispose();
    _handleController.dispose();
    _bioController.dispose();
    // Dispose focus nodes
    _nameFocus.dispose();
    _handleFocus.dispose();
    _bioFocus.dispose();
    _emailFocus.dispose();
    _locationFocus.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _profileTaskStats;
    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Profil'),
          leading: IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                child: Column(
                  children: [
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: _buildProfileHeader(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildStatisticsSection(stats),
                    const SizedBox(height: 24),
                    _buildMenuGroup('Akun', [
                      _ProfileMenuItem(
                        icon: Icons.person_outline_rounded,
                        title: 'Edit Profil / Nama',
                        onTap: _showEditProfileDialog,
                      ),
                      if (_supportsPasswordProvider)
                        _ProfileMenuItem(
                          icon: Icons.lock_outline_rounded,
                          title: 'Ubah Kata Sandi',
                          onTap: _sendPasswordReset,
                        ),
                    ]),
                    const SizedBox(height: 16),
                    _buildMenuGroup('Aplikasi', [
                      _ProfileMenuItem(
                        icon: Icons.palette_outlined,
                        title: 'Tampilan & Tema',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsPage()),
                        ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.category_outlined,
                        title: 'Kategori Tugas',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CategoryPage()),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    _buildLogoutButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
        children: [
          Hero(
            tag: 'profile_picture',
            child: GestureDetector(
              onTap: () => _showProfilePictureOptions(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(
                    color: scheme.primary,
                    width: 2.5,
                  ),
                  image:
                      _profileImage != null
                          ? DecorationImage(
                            image: MemoryImage(_profileImage!),
                            fit: BoxFit.cover,
                          )
                          : null,
                ),
                child: Stack(
                  children: [
                    if (_profileImage == null)
                      Center(
                        child: Text(
                          userName.trim().isEmpty
                              ? 'U'
                              : userName.trim().substring(0, 1).toUpperCase(),
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 34,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: Theme.of(context).textTheme.titleLarge?.fontSize,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
            child: Text(
              userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          if (userEmail.trim().isNotEmpty)
            Text(
              userEmail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                _accountEmailVerified ? 'Akun terverifikasi' : 'Akun aktif',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (userHandle.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              userHandle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (userProfession.isNotEmpty) ...[
            SizedBox(height: 6),
            Text(
              userProfession,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],

          const SizedBox(height: 14),
          if (userBio.isNotEmpty)
            Text(
              userBio,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
        ],
    );
  }

  Widget _buildStatisticsSection(Map<String, int> stats) {
    final scheme = Theme.of(context).colorScheme;
    final values = [
      ('Tugas Selesai', stats['completed'] ?? 0),
      ('Tugas Aktif', stats['pending'] ?? 0),
      ('Kategori', taskCategories.length),
    ];
    return ThemedCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          for (var index = 0; index < values.length; index++) ...[
            if (index > 0)
              SizedBox(
                height: 42,
                child: VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: scheme.outlineVariant,
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${values[index].$2}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    values[index].$1,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuGroup(String title, List<_ProfileMenuItem> items) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        ThemedCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                _buildMenuTile(items[index]),
                if (index < items.length - 1)
                  Divider(height: 1, indent: 64, color: scheme.outlineVariant),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile(_ProfileMenuItem item) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: item.onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(item.icon, color: scheme.primary, size: 21),
      ),
      title: Text(item.title),
      trailing: Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
    );
  }

  Future<void> _sendPasswordReset() async {
    final email = UserSession.instance.currentEmail.trim();
    if (email.isEmpty) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Alamat email akun belum tersedia.',
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      NotificationHelper.showSuccess(
        context: context,
        message: 'Tautan ubah kata sandi dikirim ke $email.',
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: error.message ?? 'Tautan ubah kata sandi gagal dikirim.',
      );
    }
  }

  Widget _buildLogoutButton() {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 58,
      width: double.infinity,
      child: ElevatedButton.icon(
          onPressed: () => _showLogoutDialog(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.errorContainer,
            foregroundColor: scheme.onErrorContainer,
            elevation: 0,
            side: BorderSide(color: scheme.outlineVariant),
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: Text(
            'Keluar',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
      ),
    );
  }

  // // Fungsi helper untuk navigasi focus
  // void _nextField(FocusNode currentFocus, FocusNode nextFocus) {
  //   currentFocus.unfocus();
  //   FocusScope.of(context).requestFocus(nextFocus);
  // }

  Future<void> _pickProfileImage() async {
    try {
      final image = await ImagePickerHelper.pickImage(
        context,
        maxWidth: 512,
        imageQuality: 75,
      );
      if (image == null || !mounted) return;
      final imageBytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() => _profileImage = imageBytes);
      NotificationHelper.showSuccess(
        context: context,
        message: 'Foto profil berhasil diperbarui.',
      );
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Gagal memperbarui foto profil.',
      );
    }
  }

  void _showEditProfileDialog() {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder:
          (context) => ThemedAlertDialog(
            title: const Text('Edit profil'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _nameController,
                    focusNode: _nameFocus,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Username / nama tampilan',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  SizedBox(height: 14),
                  SizedBox(height: 14),
                  TextField(
                    controller: _professionController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Peran / Profesi (opsional)',
                      prefixIcon: Icon(Icons.work_outline),
                    ),
                  ),
                  SizedBox(height: 14),
                  TextField(
                    controller: _bioController,
                    focusNode: _bioFocus,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Bio singkat (opsional)',
                      hintText: 'Ceritakan sedikit tentang dirimu',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                ),
                onPressed: () async {
                  await _saveProfile();
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
    );
  }

  Future<void> _saveProfile() async {
    final newUsername = _nameController.text.trim();
    if (newUsername.isEmpty) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Username / nama tampilan wajib diisi.',
      );
      return;
    }
    try {
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser != null) {
        await authUser.updateDisplayName(newUsername);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(authUser.uid)
            .set({'username': newUsername, 'name': newUsername}, SetOptions(merge: true));
      }
      if (!mounted) return;
      setState(() {
        userName = newUsername;
        userHandle = _handleController.text.trim();
        userBio = _bioController.text.trim();
        userEmail = _emailController.text.trim();
        userLocation = _locationController.text.trim();
        userProfession = _professionController.text.trim();
        _profileTaskStats = getTaskStatistics();
      });

      UserSession.instance.updateProfile(
        fullName: userName,
        handle: userHandle,
        bio: userBio,
        email: userEmail,
        location: userLocation,
      );
      UserSession.instance.setProfession(_professionController.text.trim());
      updateRegisteredUserProfile(
        username: UserSession.instance.currentUsername,
        fullName: userName,
        email: userEmail,
        handle: userHandle,
        location: userLocation,
        profession: UserSession.instance.profession,
        bio: userBio,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: error.message ?? 'Nama tampilan gagal diperbarui.',
      );
      return;
    } on FirebaseException catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: error.message ?? 'Profil gagal disimpan.',
      );
      return;
    }

    NotificationHelper.showSuccess(
      context: context,
      message: 'Profile berhasil disimpan!',
    );
  }

  void _showProfilePictureOptions() {
    _pickProfileImage();
  }

  void _showLogoutDialog(BuildContext context) {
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
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: scheme.error.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.logout_rounded, color: scheme.error)),
              const SizedBox(height: 16),
              Text('Keluar dari akun?', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: scheme.onSurface)),
              const SizedBox(height: 8),
              Text('Kamu perlu masuk kembali untuk mengakses akun MindPlan.', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
                const SizedBox(width: 8),
                FilledButton(style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError), onPressed: () async { Navigator.pop(dialogContext); await _performLogout(); }, child: const Text('Keluar')),
              ]),
            ]),
          ),
        );
      },
    );
  }

  Future<void> _performLogout() async {
    // Clear session data
    await UserSession.instance.logout();
    if (!mounted) return;

    // Navigate to login screen
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }
}

// Widget helper untuk Stat Card
class _ProfileMenuItem {
  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
}
