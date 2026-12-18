import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:project_application_uas/utility/notification.dart';
import '../utility/task_data.dart';
import '../utility/user_session.dart';
import '../utility/user_data.dart';
import '../utility/themed_surface.dart';
import '../utility/category_data.dart';
import '../services/auth_service.dart';
import '../utility/page_header.dart';
import 'category_page.dart';
import 'settings_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  String? _profileImagePath;
  String? _profileImageBase64;
  bool _isLoadingProfileImage = true;
  bool _isSavingProfileImage = false;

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
    _loadProfileImage();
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
    _supportsPasswordProvider =
        authUser?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ??
        false;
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
        appBar: const MindPlanPageHeader(title: 'Profil'),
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
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SettingsPage(),
                              ),
                            ),
                      ),
                      _ProfileMenuItem(
                        icon: Icons.category_outlined,
                        title: 'Kategori Tugas',
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CategoryPage(),
                              ),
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
    final photoUrl = _highResolutionPhotoUrl(
      FirebaseAuth.instance.currentUser?.photoURL,
    );
    return Column(
      children: [
        Hero(
          tag: 'profile_picture',
          child: SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    shape: CircleBorder(
                      side: BorderSide(color: scheme.primary, width: 2.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap:
                          _isSavingProfileImage
                              ? null
                              : _showProfilePicturePreview,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildAvatarImage(photoUrl, scheme),
                          if (_isSavingProfileImage)
                            ClipOval(
                              child: ColoredBox(
                                color: scheme.surface.withValues(alpha: .76),
                                child: Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -1,
                  right: -1,
                  child: Material(
                    color: scheme.primaryContainer,
                    shape: CircleBorder(
                      side: BorderSide(color: scheme.surface, width: 2),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap:
                          _isSavingProfileImage
                              ? null
                              : _showProfilePictureOptions,
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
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
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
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
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: scheme.onSurfaceVariant,
      ),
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

  String? get _activeUid => FirebaseAuth.instance.currentUser?.uid;

  String get _profileImagePreferenceKey =>
      'profile_image_path_${_activeUid ?? ''}';

  String? _highResolutionPhotoUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    return url.replaceFirst(RegExp(r'=s\d+(?:-c)?(?:-[a-z]+)?$'), '=s400-c');
  }

  Future<void> _loadProfileImage() async {
    final uid = _activeUid;
    if (uid == null) {
      if (mounted) setState(() => _isLoadingProfileImage = false);
      return;
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedPath = preferences.getString(_profileImagePreferenceKey);
      if (storedPath != null && await File(storedPath).exists()) {
        final bytes = await File(storedPath).readAsBytes();
        if (!mounted) return;
        setState(() {
          _profileImagePath = storedPath;
          _profileImage = bytes;
          _isLoadingProfileImage = false;
        });
        return;
      }

      final document =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final photoBase64 = document.data()?['photoBase64'];
      if (photoBase64 is String && photoBase64.isNotEmpty) {
        final bytes = base64Decode(photoBase64);
        if (!mounted) return;
        setState(() {
          _profileImageBase64 = photoBase64;
          _profileImage = bytes;
          _isLoadingProfileImage = false;
        });
        return;
      }
    } catch (error) {
      debugPrint('Gagal memuat foto profil kustom: $error');
    }
    if (mounted) setState(() => _isLoadingProfileImage = false);
  }

  Widget _buildAvatarImage(String? photoUrl, ColorScheme scheme) {
    final image =
        _profileImage != null
            ? Image.memory(
              _profileImage!,
              fit: BoxFit.cover,
              width: 88,
              height: 88,
            )
            : photoUrl != null
            ? Image.network(
              photoUrl,
              fit: BoxFit.cover,
              width: 88,
              height: 88,
              errorBuilder: (_, _, _) => _buildDefaultAvatar(scheme),
            )
            : _buildDefaultAvatar(scheme);
    if (_isLoadingProfileImage && _profileImage == null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          image,
          Center(
            child: CircularProgressIndicator(
              color: scheme.primary,
              strokeWidth: 2,
            ),
          ),
        ],
      );
    }
    return image;
  }

  Widget _buildDefaultAvatar(ColorScheme scheme) => Center(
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
  );

  ImageProvider<Object>? get _profileImageProvider {
    if (_profileImage != null) return MemoryImage(_profileImage!);
    final url = _highResolutionPhotoUrl(
      FirebaseAuth.instance.currentUser?.photoURL,
    );
    return url == null ? null : NetworkImage(url);
  }

  void _showProfilePicturePreview() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder:
          (_) => _ProfilePhotoPreview(
            imageProvider: _profileImageProvider,
            fallback: _buildDefaultAvatar(Theme.of(context).colorScheme),
          ),
    );
  }

  Future<void> _showProfilePictureOptions() async {
    final scheme = Theme.of(context).colorScheme;
    final hasCustomPhoto =
        _profileImagePath != null || _profileImageBase64 != null;
    final action = await showModalBottomSheet<_ProfilePhotoAction>(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (sheetContext) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ThemedCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.photo_camera_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('Ambil Foto (Kamera)'),
                      onTap:
                          () => Navigator.pop(
                            sheetContext,
                            _ProfilePhotoAction.camera,
                          ),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.photo_library_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('Pilih dari Galeri'),
                      onTap:
                          () => Navigator.pop(
                            sheetContext,
                            _ProfilePhotoAction.gallery,
                          ),
                    ),
                    if (hasCustomPhoto &&
                        FirebaseAuth.instance.currentUser?.photoURL != null)
                      ListTile(
                        leading: Icon(
                          Icons.account_circle_outlined,
                          color: scheme.primary,
                        ),
                        title: const Text('Gunakan Foto Akun Google'),
                        onTap:
                            () => Navigator.pop(
                              sheetContext,
                              _ProfilePhotoAction.google,
                            ),
                      ),
                  ],
                ),
              ),
            ),
          ),
    );
    if (!mounted) return;
    switch (action) {
      case _ProfilePhotoAction.camera:
        await _pickAndSaveProfileImage(ImageSource.camera);
        return;
      case _ProfilePhotoAction.gallery:
        await _pickAndSaveProfileImage(ImageSource.gallery);
        return;
      case _ProfilePhotoAction.google:
        await _useGoogleProfilePhoto();
        return;
      case null:
        return;
    }
  }

  Future<void> _pickAndSaveProfileImage(ImageSource source) async {
    final uid = _activeUid;
    if (uid == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        imageQuality: 55,
      );
      if (picked == null || !mounted) return;
      final scheme = Theme.of(context).colorScheme;
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Potong Foto Profil',
            toolbarColor: scheme.surface,
            toolbarWidgetColor: scheme.onSurface,
            activeControlsWidgetColor: scheme.primary,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Potong Foto Profil',
            aspectRatioLockEnabled: true,
          ),
        ],
      );
      if (cropped == null || !mounted) return;
      setState(() => _isSavingProfileImage = true);
      final bytes = await File(cropped.path).readAsBytes();
      final directory = await getApplicationDocumentsDirectory();
      final permanentFile = File(
        '${directory.path}${Platform.pathSeparator}profile_$uid.jpg',
      );
      await permanentFile.writeAsBytes(bytes, flush: true);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _profileImagePreferenceKey,
        permanentFile.path,
      );
      if (!mounted) return;
      setState(() {
        _profileImagePath = permanentFile.path;
        _profileImageBase64 = base64Encode(bytes);
        _profileImage = bytes;
      });
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'photoBase64': base64Encode(bytes),
        }, SetOptions(merge: true));
        if (!mounted) return;
        NotificationHelper.showSuccess(
          context: context,
          message: 'Foto profil berhasil diperbarui.',
        );
      } catch (error) {
        debugPrint('Backup foto profil ke Firestore gagal: $error');
        if (!mounted) return;
        NotificationHelper.showWarning(
          context: context,
          message: 'Foto tersimpan di perangkat, tetapi backup cloud gagal.',
        );
      }
    } catch (error) {
      debugPrint('Gagal menyimpan foto profil: $error');
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Gagal memperbarui foto profil.',
      );
    } finally {
      if (mounted && _isSavingProfileImage) {
        setState(() => _isSavingProfileImage = false);
      }
    }
  }

  Future<void> _useGoogleProfilePhoto() async {
    final uid = _activeUid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'photoBase64': FieldValue.delete(),
      }, SetOptions(merge: true));
      final preferences = await SharedPreferences.getInstance();
      final path = preferences.getString(_profileImagePreferenceKey);
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
      await preferences.remove(_profileImagePreferenceKey);
      if (!mounted) return;
      setState(() {
        _profileImage = null;
        _profileImagePath = null;
        _profileImageBase64 = null;
      });
      NotificationHelper.showSuccess(
        context: context,
        message: 'Foto akun Google digunakan kembali.',
      );
    } catch (error) {
      debugPrint('Gagal menghapus foto profil kustom: $error');
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        message: 'Foto kustom gagal dihapus.',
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
            .set({
              'username': newUsername,
              'name': newUsername,
            }, SetOptions(merge: true));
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
                        await _performLogout();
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

  Future<void> _performLogout() async {
    // Clear session data
    await AuthService().signOut();
    if (!mounted) return;

    // Navigate to login screen
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/get-started',
      (route) => false,
    );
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

enum _ProfilePhotoAction { camera, gallery, google }

class _ProfilePhotoPreview extends StatefulWidget {
  const _ProfilePhotoPreview({
    required this.imageProvider,
    required this.fallback,
  });

  final ImageProvider<Object>? imageProvider;
  final Widget fallback;

  @override
  State<_ProfilePhotoPreview> createState() => _ProfilePhotoPreviewState();
}

class _ProfilePhotoPreviewState extends State<_ProfilePhotoPreview> {
  final TransformationController _transformationController =
      TransformationController();
  bool _zoomed = false;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.imageProvider;
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: Hero(
              tag: 'profile_picture',
              child: GestureDetector(
                onDoubleTap: () {
                  setState(() => _zoomed = !_zoomed);
                  _transformationController.value =
                      _zoomed
                          ? Matrix4.diagonal3Values(2.5, 2.5, 1)
                          : Matrix4.identity();
                },
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1,
                  maxScale: 4,
                  child:
                      provider == null
                          ? SizedBox(
                            width: 280,
                            height: 280,
                            child: widget.fallback,
                          )
                          : Image(
                            image: provider,
                            fit: BoxFit.contain,
                            errorBuilder:
                                (_, _, _) => SizedBox(
                                  width: 280,
                                  height: 280,
                                  child: widget.fallback,
                                ),
                          ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            right: 16,
            child: IconButton.filledTonal(
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: .18),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
