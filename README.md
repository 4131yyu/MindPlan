<div align="center">

# 📋 MindPlan

### Atur tugas kuliah, kejar deadline, selesaikan dengan tenang.

![Versi](https://img.shields.io/badge/Versi-v1.1.0-6C63FF?style=for-the-badge)
![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Firestore](https://img.shields.io/badge/Cloud%20Firestore-FF6F00?style=for-the-badge&logo=firebase&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

[⬇️ Unduh Rilis Terbaru](../../releases) · [🚀 Panduan Developer](#-panduan-pengembangan--build-untuk-developer)

</div>

---

## 📖 Tentang MindPlan

**MindPlan** adalah aplikasi pengelola tugas kuliah berbasis **Flutter** dan **Firebase**. MindPlan membantu mahasiswa **mencatat, memprioritaskan, dan menyelesaikan tugas beserta tenggat waktunya** secara terstruktur, lengkap dengan pengingat deadline, sinkronisasi cloud, dan statistik progres.

> 💡 Tidak ada lagi tugas yang terlewat. Catat, jadwalkan, ingatkan, selesai.

**Versi terbaru: `v1.1.0`**

---

## ✨ Fitur Utama

### 📝 Manajemen Tugas Lengkap
Tambah, edit, dan hapus tugas, lengkap dengan halaman **detail tugas** yang mendukung **tautan/link aktif** (langsung bisa dibuka dari aplikasi), **filter status**, dan **tenggat waktu**.

### 🔔 Pengingat Deadline Presisi
- Notifikasi lokal terjadwal dengan mode `exactAllowWhileIdle`, sehingga pengingat tetap tepat waktu meski perangkat dalam kondisi idle.
- **Pemulihan otomatis** jadwal pengingat setelah perangkat di-restart.
- **Panduan izin** notifikasi dan pengecualian *Battery Optimization* agar pengingat tidak dimatikan sistem.

### ☁️ Autentikasi & Sinkronisasi Cloud
- Login dengan **Email/Password** atau **Google Sign-In**.
- Sinkronisasi data **real-time** melalui **Cloud Firestore**, dengan arsitektur *local-first* agar perubahan langsung tampil tanpa menunggu koneksi.

### 🎨 Kustomisasi Antarmuka & Statistik
- Tema **Light / Dark**, pilihan **warna aksen**, dan **gaya UI**.
- **Statistik** ringkasan progres penyelesaian tugas.

### Fitur Pendukung

| | Fitur | Deskripsi |
|---|---|---|
| 📚 | **Mata Kuliah / Kategori** | Kelompokkan tugas per mata kuliah agar mudah dicari. |
| 🎯 | **Prioritas** | Tentukan tingkat prioritas supaya tahu mana yang harus dikerjakan lebih dulu. |
| ✅ | **Sub-Tasks** | Pecah tugas besar menjadi *checklist* bertahap. |
| 🔍 | **Pencarian & Filter Cepat** | Temukan tugas berdasarkan judul, deskripsi, atau mata kuliah. |
| 🗓️ | **Tampilan Kalender** | Lihat jadwal dan deadline dalam satu pandangan. |
| 📷 | **Lampiran Foto Catatan** | Tambahkan foto dengan kompresi otomatis agar hemat penyimpanan. |
| 👆 | **Gestur Swipe** | Kelola kartu tugas dengan geser yang interaktif. |
| 📱 | **Layout Responsif** | Tampilan menyesuaikan layar ponsel maupun tablet. |

---

## 🔥 Keunggulan

### 🔒 Data Terisolasi per Akun
Setiap pengguna memiliki ruang penyimpanan sendiri di Cloud Firestore (`users/{uid}`) yang dilindungi aturan keamanan berbasis UID. Data tetap aman, privat, dan tersinkronisasi di berbagai perangkat.

### ⚡ Cepat Tanpa Menunggu
Tambah, edit, selesaikan, atau hapus tugas, hasilnya langsung muncul di layar tanpa *loading* lama. Sinkronisasi ke cloud berjalan otomatis di belakang layar.

### 🎓 Dirancang untuk Mahasiswa
Mulai dari pengelompokan mata kuliah, prioritas, sub-tasks, kalender, hingga statistik progres, semuanya dibuat untuk alur kerja tugas perkuliahan.

---

## 📸 Tampilan Aplikasi

| Beranda | Jadwal | Statistik | Kategori |
|:---:|:---:|:---:|:---:|
| ![Beranda](screenshots/home.png) | ![Jadwal](screenshots/calendar.png) | ![Statistik](screenshots/stats.png) | ![Kategori](screenshots/category.png) |

---

## 📦 Panduan Instalasi (Untuk Pengguna)

### 1. Unduh APK dari GitHub Releases

1. Buka halaman [**Releases**](../../releases) dan pilih rilis **v1.1.0**.
2. Di bagian **Assets**, unduh salah satu file APK sesuai perangkatmu:

| File | Untuk perangkat |
|---|---|
| **`MindPlan-v1.1.0-arm64.apk`** | Mayoritas HP Android modern (64-bit). **Pilih ini jika ragu.** |
| **`MindPlan-v1.1.0-arm32.apk`** | HP Android lama (32-bit). |

> 💡 Hampir semua HP Android keluaran beberapa tahun terakhir memakai arsitektur 64-bit. Jika file `arm64` gagal terpasang, coba versi `arm32`.

### 2. Izinkan Instalasi dari Sumber Tidak Dikenal

Buka file APK yang sudah diunduh. Jika diminta, aktifkan **Izinkan dari sumber ini** (*Pengaturan → Keamanan / Aplikasi*). Izin ini muncul karena aplikasi dipasang di luar Play Store dan bisa dinonaktifkan lagi setelah instalasi selesai.

### 3. Izin yang Perlu Diaktifkan Saat Pertama Kali Membuka Aplikasi

Agar pengingat deadline berjalan optimal, aktifkan:

- 🔔 **Izin notifikasi**, supaya pengingat bisa tampil.
- 🔋 **Pengecualian Battery Optimization** (pilih *Tidak dibatasi* / *Unrestricted* untuk MindPlan), supaya sistem tidak menghentikan pengingat di latar belakang. Aplikasi menyediakan panduannya.
- ⏰ Izin tambahan seperti **alarm dan pengingat** jika diminta oleh sistem Android perangkatmu.

Setelah itu, daftar atau masuk dengan Email atau Google, lalu mulai catat tugasmu.

---

## 🚀 Panduan Pengembangan & Build (Untuk Developer)

### Informasi Penting

| Item | Nilai |
|---|---|
| **`applicationId`** | `com.mindplan.app` |
| **Konfigurasi Firebase** | Butuh `android/app/google-services.json` (tidak disertakan di repo) |
| **Platform target** | Android |

### Prasyarat
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- Android Studio / VS Code
- Project Firebase milik sendiri (Authentication & Cloud Firestore aktif)

### Menjalankan Aplikasi

```bash
# 1. Clone repository
git clone https://github.com/4131yyu/MindPlan.git
cd MindPlan

# 2. Install dependency
flutter pub get

# 3. Jalankan aplikasi
flutter run
```

### Build Release (APK per Arsitektur)

```bash
flutter build apk --release --split-per-abi
```

Hasil build ada di `build/app/outputs/flutter-apk/`:

| File hasil build | Untuk rilis |
|---|---|
| `app-arm64-v8a-release.apk` | Ganti nama menjadi `MindPlan-v1.1.0-arm64.apk` |
| `app-armeabi-v7a-release.apk` | Ganti nama menjadi `MindPlan-v1.1.0-arm32.apk` |
| `app-x86_64-release.apk` | Untuk emulator, tidak perlu dirilis |

Unggah kedua file APK ke halaman **Releases** sebagai asset.

### 🔥 Konfigurasi Firebase (wajib untuk yang clone repo)

> ⚠️ **Penting:** file `google-services.json` **tidak disertakan** di repository ini (sudah masuk `.gitignore`).
> Kalau kamu clone repo ini, kamu perlu membuat **project Firebase sendiri**. Data aplikasi hasil build kamu akan tersimpan di Firebase milikmu, bukan milik developer.
>
> Kalau kamu hanya ingin memakai aplikasinya, unduh APK dari halaman [Releases](../../releases). Tidak perlu setup apa pun.

1. Buat project di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan **Authentication** (Email/Password dan Google).
3. Aktifkan **Cloud Firestore**.
4. Tambahkan aplikasi Android dengan package name `com.mindplan.app` (atau ganti sesuai `applicationId` di `android/app/build.gradle.kts`).
5. Unduh `google-services.json`, lalu letakkan di `android/app/google-services.json`.
6. Daftarkan **SHA-1** debug/release key di pengaturan project Firebase supaya Google Sign-In berfungsi.
   ```bash
   cd android
   ./gradlew signingReport
   ```
7. Pasang **rules Firestore** (lihat bagian di bawah), lalu klik **Publish**.
8. Jalankan `flutter pub get` dan `flutter run`.

### 🔐 Aturan Keamanan Firestore

Setiap pengguna hanya bisa mengakses data miliknya sendiri. Koleksi lain yang tidak terdaftar otomatis ditolak.

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Profil hanya bisa dibaca/diubah oleh pemiliknya.
    match /users/{uid} {
      allow read: if request.auth != null && request.auth.uid == uid;
      allow create, update: if request.auth != null
        && request.auth.uid == uid
        && request.resource.data.uid == uid;
      allow delete: if request.auth != null && request.auth.uid == uid;

      // Tugas milik user yang sedang login
      match /tasks/{taskId} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }

      // Kategori mata kuliah milik user yang sedang login
      match /categories/{categoryId} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
    }

    // Dokumen username hanya berisi UID pemilik dan waktu pembuatan.
    // `get` publik dipakai untuk cek ketersediaan username saat registrasi; `list` dimatikan.
    match /usernames/{username} {
      allow get: if true;
      allow list: if false;
      allow create: if request.auth != null
        && request.resource.data.uid == request.auth.uid
        && request.resource.data.keys().hasOnly(['uid', 'createdAt']);
      allow update: if request.auth != null
        && resource.data.uid == request.auth.uid
        && request.resource.data.uid == request.auth.uid
        && request.resource.data.keys().hasOnly(['uid', 'createdAt']);
      allow delete: if request.auth != null
        && resource.data.uid == request.auth.uid;
    }
  }
}
```

### 🛡️ Tips Keamanan untuk Project Firebase Kamu

- Batasi **API key Android** di Google Cloud Console (*APIs & Services → Credentials*) dengan package name dan SHA-1 aplikasi.
- Jangan pernah memakai rules `allow read, write: if true;` untuk data pribadi.
- Pertimbangkan **Firebase App Check** (Play Integrity) sebelum aplikasi dibagikan luas.
- Jika memakai paket Blaze, pasang **budget alert** agar tagihan tidak mengejutkan.

---

## 🛠️ Teknologi yang Digunakan

| Kategori | Teknologi |
|---|---|
| **Framework & Bahasa** | Flutter & Dart |
| **Autentikasi** | Firebase Authentication (Email/Password & Google Sign-In) |
| **Database Cloud** | Cloud Firestore (*local-first*, sinkronisasi *real-time* per pengguna) |
| **Notifikasi** | `flutter_local_notifications`, `timezone` |
| **Media & Utilitas** | `image_picker`, `url_launcher` |
| **Penyimpanan Lokal** | `shared_preferences` |

---

## 🗂️ Struktur Data

```
users/{uid}
 ├── tasks/        → tugas, deadline, prioritas, sub-tasks, lampiran
 └── categories/   → mata kuliah / kategori

usernames/{username} → { uid, createdAt }  (untuk cek ketersediaan username)
```

---

## 📄 Lisensi

Proyek ini dirilis di bawah [MIT License](LICENSE).

---

## 👨‍💻 Pengembang

**Muhammad Abiyyu Salam**
Mahasiswa S1 Ilmu Komputer, Universitas Bumigora

[![GitHub](https://img.shields.io/badge/GitHub-4131yyu-181717?style=flat&logo=github&logoColor=white)](https://github.com/4131yyu)
[![Instagram](https://img.shields.io/badge/Instagram-@abiyyusalam__-E4405F?style=flat&logo=instagram&logoColor=white)](https://instagram.com/abiyyusalam_)

---

<div align="center">

Dibuat dengan ❤️ dan Flutter

⭐ Kalau suka dengan project ini, jangan lupa kasih bintang!

</div>
