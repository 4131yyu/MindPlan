<div align="center">

# 📋 MindPlan

### Atur tugas kuliah, kejar deadline, selesaikan dengan tenang.

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Firestore](https://img.shields.io/badge/Cloud%20Firestore-FF6F00?style=for-the-badge&logo=firebase&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)

</div>

---

## 📖 Tentang MindPlan

**MindPlan** adalah aplikasi manajemen tugas (*to-do list*) dan perencana perkuliahan berbasis mobile. MindPlan membantu mahasiswa **mencatat, memprioritaskan, dan menyelesaikan tugas kuliah beserta deadline-nya** secara terstruktur, semua dalam satu aplikasi yang cepat, rapi, dan aman.

> 💡 Tidak ada lagi tugas yang terlewat. Catat, jadwalkan, ingatkan, selesai.

---

## ✨ Fitur Utama

| | Fitur | Deskripsi |
|---|---|---|
| ☁️ | **Sinkronisasi Cloud** | Data tugas dan kategori tersimpan di Cloud Firestore, tersinkron di berbagai perangkat. |
| 🔐 | **Login Aman** | Masuk dengan Email/Password atau Google Sign-In. |
| ⚡ | **Respons Instan** | Arsitektur *local-first*: perubahan langsung tampil, lalu disinkronkan otomatis ke cloud. |
| 📚 | **Mata Kuliah / Kategori** | Kelompokkan tugas per mata kuliah agar mudah dicari. |
| 🎯 | **Prioritas** | Tentukan tingkat prioritas supaya tahu mana yang harus dikerjakan lebih dulu. |
| ✅ | **Sub-Tasks** | Pecah tugas besar menjadi *checklist* bertahap. |
| 🔍 | **Pencarian & Filter Cepat** | Temukan tugas berdasarkan judul, deskripsi, atau mata kuliah, lalu saring sesuai kebutuhan. |
| 🗓️ | **Tampilan Kalender** | Lihat jadwal dan deadline dalam satu pandangan. |
| 📊 | **Statistik Progres** | Pantau perkembangan penyelesaian tugasmu. |
| 🔔 | **Pengingat Deadline** | Notifikasi terjadwal supaya tidak kelewatan. |
| 📷 | **Lampiran Foto Catatan** | Tambahkan foto dengan kompresi otomatis agar hemat penyimpanan. |
| 🌙 | **Dark Mode** | Nyaman dipakai siang maupun malam. |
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

## 🚀 Menjalankan Aplikasi

### Prasyarat
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- Android Studio / VS Code
- Project Firebase milik sendiri (Authentication & Cloud Firestore aktif)

### Langkah-langkah

```bash
# 1. Clone repository
git clone https://github.com/4131yyu/MindPlan.git
cd MindPlan

# 2. Install dependency
flutter pub get

# 3. Jalankan aplikasi
flutter run
```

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

## 🗂️ Struktur Data

```
users/{uid}
 ├── tasks/        → tugas, deadline, prioritas, sub-tasks, lampiran
 └── categories/   → mata kuliah / kategori

usernames/{username} → { uid, createdAt }  (untuk cek ketersediaan username)
```

---

## 📸 Tampilan Aplikasi

| Beranda | Jadwal | Statistik | Kategori |
|:---:|:---:|:---:|:---:|
| ![Beranda](screenshots/home.png) | ![Jadwal](screenshots/calendar.png) | ![Statistik](screenshots/stats.png) | ![Kategori](screenshots/category.png) |

---

## 📦 Download

Ingin langsung mencoba MindPlan di Android? Cukup 3 langkah:

1. Buka halaman [**Releases**](../../releases) lalu unduh file **`MindPlan-v1.0.1.apk`**.
2. Buka file APK yang sudah diunduh, lalu izinkan **instalasi dari sumber tidak dikenal** jika diminta (*Pengaturan → Keamanan / Aplikasi → Izinkan dari sumber ini*).
3. Ketuk **Install**, buka MindPlan, lalu daftar atau masuk dengan Email atau Google.

> 💡 Pesan izin instalasi dari sumber tidak dikenal muncul karena aplikasi dipasang di luar Play Store. Kamu bisa menonaktifkan izin itu lagi setelah instalasi selesai.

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
