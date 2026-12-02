import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:project_application_uas/utility/notification.dart';
import 'dart:typed_data';
import '../utility/task_data.dart';
import '../utility/user_session.dart';
import '../utility/user_data.dart';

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

  // Animation controllers
  late AnimationController _fadeAnimationController;
  late AnimationController _slideAnimationController;
  late AnimationController _scaleAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  // Variabel untuk menyimpan foto profil
  Uint8List? _profileImage;
  final ImagePicker _picker = ImagePicker();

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
  final List<String> _availableLocations = [
    'Mataram, Indonesia',
    'Jakarta, Indonesia',
    'Surabaya, Indonesia',
    'Bandung, Indonesia',
    'Medan, Indonesia',
    'Semarang, Indonesia',
    'Makassar, Indonesia',
    'Palembang, Indonesia',
    'Denpasar, Indonesia',
    'Yogyakarta, Indonesia',
    'Malang, Indonesia',
    'Solo, Indonesia',
    'Balikpapan, Indonesia',
    'Pontianak, Indonesia',
    'Banjarmasin, Indonesia',
    'Pekanbaru, Indonesia',
    'Batam, Indonesia',
    'Manado, Indonesia',
    'Ambon, Indonesia',
    'Jayapura, Indonesia',
    'Lombok, Indonesia',
    'Flores, Indonesia',
    'Kupang, Indonesia',
    'Lokasi Lainnya...',
  ];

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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text('Profil'),
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      // appBar: AppBar(
      //   backgroundColor: const Color(0xFF6488B5),
      //   foregroundColor: Colors.black,
      //   title: Text(
      //     'Profile User',
      //     style: TextStyle(fontWeight: FontWeight.bold),
      //   ),
      //   centerTitle: true,
      //   leading: IconButton(
      //     icon: const Icon(Icons.arrow_back),
      //     onPressed: () => Navigator.pop(context),
      //   ),
      //   actions: [
      //     IconButton(
      //       icon: const Icon(Icons.edit_square),
      //       onPressed: () => _showEditProfileDialog(),
      //     ),
      //   ],
      // ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 32.h),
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

            SizedBox(height: 24.h),

            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildStatisticsSection(stats),
              ),
            ),

            SizedBox(height: 28.h),

            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildLogoutButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(22.sp),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Hero(
            tag: 'profile_picture',
            child: GestureDetector(
              onTap: () => _showProfilePictureOptions(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 96.w,
                height: 96.h,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: .25),
                    width: 2,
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
                            fontSize: 34.sp,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.all(5.sp),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          size: 16.sp,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),

          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
            child: Text(userName),
          ),
          SizedBox(height: 4.h),
          if (userEmail.trim().isNotEmpty)
            Text(
              userEmail,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          if (userHandle.trim().isNotEmpty) ...[
            SizedBox(height: 9.h),
            Container(
              constraints: BoxConstraints(maxWidth: 300.w),
              padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.alternate_email_rounded,
                    color: scheme.primary,
                    size: 16.sp,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: SelectableText(
                      userHandle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (userProfession.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              userProfession,
              style: TextStyle(fontSize: 13.sp, color: scheme.onSurfaceVariant),
            ),
          ],

          SizedBox(height: 14.h),
          if (userBio.isNotEmpty)
            Text(
              userBio,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.sp, color: scheme.onSurfaceVariant),
            ),
          SizedBox(height: 20.h),
          OutlinedButton.icon(
            onPressed: _showEditProfileDialog,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profil'),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.primary,
              side: BorderSide(color: scheme.primary.withValues(alpha: .35)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 11.h),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsSection(Map<String, int> stats) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, bottom: 12.h),
          child: Text(
            'Produktivitas',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: 'Total tugas',
                value: stats['total'] ?? 0,
                icon: Icons.checklist_rounded,
                color: scheme.primary,
              ),
            ),
            SizedBox(width: 9.w),
            Expanded(
              child: _StatCard(
                title: 'Selesai',
                value: stats['completed'] ?? 0,
                icon: Icons.check_circle_outline_rounded,
                color: const Color(0xFF588A72),
              ),
            ),
            SizedBox(width: 9.w),
            Expanded(
              child: _StatCard(
                title: 'Tertunda',
                value: stats['pending'] ?? 0,
                icon: Icons.pending_outlined,
                color: const Color(0xFFB88952),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLogoutButton() {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 58.h,
      width: double.infinity,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        child: ElevatedButton.icon(
          onPressed: () {
            _showLogoutDialog(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.errorContainer,
            foregroundColor: scheme.onErrorContainer,
            padding: EdgeInsets.symmetric(vertical: 16.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r),
            ),
          ),
          icon: const Icon(Icons.logout),
          label: Text(
            'Logout',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  // // Fungsi helper untuk navigasi focus
  // void _nextField(FocusNode currentFocus, FocusNode nextFocus) {
  //   currentFocus.unfocus();
  //   FocusScope.of(context).requestFocus(nextFocus);
  // }

  // Fungsi untuk memilih lokasi
  void _showLocationPicker() {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Pilih Lokasi'),
            content: SizedBox(
              width: double.maxFinite,
              height: 400.h,
              child: Column(
                children: [
                  // Search field
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Cari atau tulis lokasi',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      // Optional: implement search filtering
                    },
                  ),
                  SizedBox(height: 16.h),
                  // List of predefined locations
                  Expanded(
                    child: ListView.builder(
                      itemCount: _availableLocations.length,
                      itemBuilder: (context, index) {
                        final location = _availableLocations[index];
                        return ListTile(
                          leading: Icon(
                            location == 'Lokasi Lainnya...'
                                ? Icons.edit_location
                                : Icons.location_on,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(location),
                          onTap: () {
                            if (location == 'Lokasi Lainnya...') {
                              // Allow custom location input
                              Navigator.pop(context);
                              return;
                            }
                            setState(() {
                              _locationController.text = location;
                              userLocation = location;
                            });
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    userLocation = _locationController.text.trim();
                  });
                  Navigator.pop(context);
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
    );
  }

  // Fungsi untuk memilih gambar dari kamera
  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );

      if (image != null) {
        final imageBytes = await image.readAsBytes();
        if (!mounted) return;
        setState(() {
          _profileImage = imageBytes;
        });

        if (!mounted) return;

        // ScaffoldMessenger.of(context).showSnackBar(
        //   const SnackBar(
        //     content: Text('Foto profil berhasil diambil dari kamera'),
        //     backgroundColor: const Color(0xFF588A72),
        //   ),
        // );
        NotificationHelper.showSuccess(
          context: context,
          message: 'Foto profil berhasil diambil dari kamera',
        );
      }
    } catch (e) {
      // ScaffoldMessenger.of(context).showSnackBar(
      //   const SnackBar(
      //     content: Text('Gagal mengambil foto dari kamera'),
      //     backgroundColor: const Color(0xFFB96C72),
      //   ),
      // );
      NotificationHelper.showError(
        context: context,
        message: 'Gagal mengambil foto dari kamera',
      );
    }
  }

  // Fungsi untuk memilih gambar dari galeri
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );

      if (image != null) {
        final imageBytes = await image.readAsBytes();
        if (!mounted) return;
        setState(() {
          _profileImage = imageBytes;
        });

        if (!mounted) return;

        // ScaffoldMessenger.of(context).showSnackBar(
        //   const SnackBar(
        //     content: Text('Foto profil berhasil dipilih dari galeri'),
        //     backgroundColor: const Color(0xFF588A72),
        //   ),
        // );
        NotificationHelper.showSuccess(
          context: context,
          message: 'Foto profil berhasil dipilih dari galeri',
        );
      }
    } catch (e) {
      // ScaffoldMessenger.of(context).showSnackBar(
      //   const SnackBar(
      //     content: Text('Gagal memilih foto dari galeri'),
      //     backgroundColor: const Color(0xFFB96C72),
      //   ),
      // );
      NotificationHelper.showError(
        context: context,
        message: 'Gagal memilih foto dari galeri',
      );
    }
  }

  // Fungsi untuk menghapus foto profil
  void _removeProfilePicture() {
    setState(() {
      _profileImage = null;
    });

    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(
    //     content: Text('Foto profil berhasil dihapus'),
    //     backgroundColor: const Color(0xFFB88952),
    //   ),
    // );
    NotificationHelper.showInfo(
      context: context,
      message: 'Foto profil berhasil dihapus',
    );
  }

  void _showEditProfileDialog() {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder:
          (context) => AlertDialog(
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
                      labelText: 'Nama lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  TextField(
                    controller: _handleController,
                    focusNode: _handleFocus,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Username / akun media sosial',
                      hintText: '@username atau tautan profil',
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                      suffixIcon: IconButton(
                        tooltip: 'Tempel dari clipboard',
                        icon: const Icon(Icons.content_paste_rounded),
                        onPressed: _pasteSocialHandle,
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  TextField(
                    controller: _professionController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Peran / Profesi (opsional)',
                      prefixIcon: Icon(Icons.work_outline),
                    ),
                  ),
                  SizedBox(height: 14.h),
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
                onPressed: () {
                  _saveProfile();
                  Navigator.of(context).pop();
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
    );
  }

  Future<void> _pasteSocialHandle() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pastedText = data?.text?.trim();
    if (pastedText == null || pastedText.isEmpty) return;
    _handleController.text = pastedText;
    _handleController.selection = TextSelection.collapsed(
      offset: _handleController.text.length,
    );
  }

  void _saveProfile() {
    setState(() {
      userName = _nameController.text.trim();
      userHandle = _handleController.text.trim();
      userBio = _bioController.text.trim();
      userEmail = _emailController.text.trim();
      userLocation = _locationController.text.trim();
      userProfession = _professionController.text.trim();
      _profileTaskStats = getTaskStatistics();
    });

    // Update session data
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

    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(
    //     content: Text('Profile berhasil disimpan!'),
    //     backgroundColor: const Color(0xFF588A72),
    //   ),
    // );
    NotificationHelper.showSuccess(
      context: context,
      message: 'Profile berhasil disimpan!',
    );
  }

  void _showProfilePictureOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 300),
            padding: MediaQuery.of(context).viewInsets,
            child: Wrap(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.photo_camera,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImageFromCamera();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_library,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImageFromGallery();
                  },
                ),
                if (_profileImage != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete,
                      color: const Color(0xFFB96C72),
                    ),
                    title: const Text('Hapus Foto Profil'),
                    onTap: () {
                      Navigator.pop(context);
                      _removeProfilePicture();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.cancel, color: Colors.grey),
                  title: const Text('Batal'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Logout'),
          content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _performLogout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.errorContainer,
                foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
              ),
              child: const Text('Logout'),
            ),
          ],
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
class _StatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 13.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(7.sp),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: color, size: 18.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 21.sp,
              height: 1,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            title,
            style: TextStyle(fontSize: 10.sp, color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
