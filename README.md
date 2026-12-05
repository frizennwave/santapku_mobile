<p align="center">
  <img src="assets/logo-santapku.png" alt="Logo SantapKu" width="420">
</p>

<p align="center">
  <b>Aplikasi mobile pemesanan makanan kantin kampus</b><br>
  Mini Project Mobile Programming 2026 • Kelompok 5
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Dart%203.14+-02569B?logo=flutter&logoColor=white">
  <img alt="State" src="https://img.shields.io/badge/State-Provider-2563EB">
  <img alt="Firebase" src="https://img.shields.io/badge/Push-Firebase%20Cloud%20Messaging-FFCA28?logo=firebase&logoColor=black">
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white">
</p>

---

## Daftar Isi

1. [Tentang SantapKu](#1-tentang-santapku)
2. [Fitur](#2-fitur)
3. [Tampilan Aplikasi](#3-tampilan-aplikasi)
4. [Teknologi](#4-teknologi)
5. [Prasyarat](#5-prasyarat)
6. [Instalasi dan Menjalankan](#6-instalasi-dan-menjalankan)
7. [Alamat API](#7-alamat-api)
8. [Akun Uji](#8-akun-uji)
9. [Push Notification (FCM)](#9-push-notification-fcm)
10. [Struktur Proyek](#10-struktur-proyek)
11. [Catatan Pengembangan](#11-catatan-pengembangan)
12. [Troubleshooting](#12-troubleshooting)
13. [Tim dan Dosen Pengampu](#13-tim-dan-dosen-pengampu)

---

## 1. Tentang SantapKu

**SantapKu** adalah aplikasi mobile untuk memesan makanan dan minuman di kantin kampus tanpa antre. Pelanggan melihat menu dan stok, memesan lewat keranjang, membayar, lalu memantau status pesanan lewat notifikasi. Admin kantin mengelola menu, stok, pesanan, dan pembayaran.

> Slogan: **Pesan dulu, santap tanpa antre**

Repositori ini berisi **aplikasi Flutter (client)**. Aplikasi memanggil **REST API Laravel** yang berada di repositori terpisah: [frizennwave/SantapKu](https://github.com/frizennwave/SantapKu). **Backend harus berjalan lebih dulu** agar aplikasi dapat dipakai.

Satu aplikasi melayani dua peran. Setelah login, tampilan dipilih otomatis berdasarkan peran akun: `user` masuk ke aplikasi pemesan, `admin` masuk ke aplikasi pengelola kantin.

---

## 2. Fitur

### Peran User (pemesan)

| Fitur | Keterangan |
|---|---|
| Register dan Login | Daftar akun, masuk, sesi tersimpan di perangkat |
| Beranda | Pesanan aktif (maks. 2), kategori, menu populer, menu terbaru |
| Menu | Pencarian nama, filter kategori, daftar bertahap (muat lagi) |
| Detail menu | Gambar, deskripsi, harga, stok, catatan pesanan |
| Keranjang | Ubah jumlah, hapus, peringatan bila stok tidak cukup |
| Checkout | Pilih metode pembayaran **Tunai / Transfer / QRIS**, catatan pesanan |
| Pembayaran | Daftar rekening (nomor bisa disalin), gambar QRIS dengan tombol **Unduh QRIS** ke galeri, unggah bukti pembayaran |
| Riwayat pesanan | Daftar semua pesanan, detail dengan linimasa status, batalkan pesanan `pending` |
| Notifikasi | Daftar notifikasi, lencana belum dibaca, tandai dibaca, **push notification** |
| Profil | Ubah nama, email, telepon, foto, password; keluar |

### Peran Admin (pengelola kantin)

| Fitur | Keterangan |
|---|---|
| Dashboard | Pesanan hari ini, pesanan menunggu, pendapatan hari ini dan total, stok menipis, pesanan terbaru |
| Pesanan masuk | Cari kode/nama pemesan, filter status, daftar bertahap |
| Detail pesanan | Terima atau tolak (dengan alasan), ubah status sampai selesai, lihat bukti pembayaran, verifikasi lunas |
| Kelola menu | Cari, filter, tambah, ubah, hapus menu dengan foto dan stok |
| Kelola kategori | Tambah, ubah, hapus kategori makanan/minuman |
| Rekening dan QRIS | Kelola rekening transfer dan gambar QRIS, aktif/nonaktif |
| Notifikasi dan Profil | Sama seperti user; notifikasi pesanan membuka detail pesanan versi admin |

**Alur status pesanan** (mengikuti aturan backend):

```
pending ─► diterima ─► diproses ─► siap_diambil ─► selesai
   │
   ├─► ditolak     (oleh admin, wajib alasan)
   └─► dibatalkan  (oleh user, hanya saat pending)
```

Stok dikurangi saat admin **menerima** pesanan. Untuk transfer dan QRIS, pembayaran menjadi `lunas` setelah admin memverifikasi bukti.

---

## 3. Tampilan Aplikasi

### Umum

| Login | Register |
|:---:|:---:|
| <img src="docs/login.png" width="240"> | <img src="docs/register.png" width="240"> |

### Peran User

| Beranda | Menu | Detail menu |
|:---:|:---:|:---:|
| <img src="docs/user_screen/home.png" width="220"> | <img src="docs/user_screen/menu.png" width="220"> | <img src="docs/user_screen/detail_menu.png" width="220"> |

| Keranjang | Checkout | Pembayaran |
|:---:|:---:|:---:|
| <img src="docs/user_screen/keranjang.png" width="220"> | <img src="docs/user_screen/checkout.png" width="220"> | <img src="docs/user_screen/pembayaran.png" width="220"> |

| Riwayat pesanan | Detail pesanan | Notifikasi |
|:---:|:---:|:---:|
| <img src="docs/user_screen/riwayat_pesanan.png" width="220"> | <img src="docs/user_screen/detail_pesanan.png" width="220"> | <img src="docs/user_screen/notifikasi.png" width="220"> |

| Push notification | Profil |
|:---:|:---:|
| <img src="docs/user_screen/notification.png" width="220"> | <img src="docs/user_screen/profil.png" width="220"> |

### Peran Admin

| Dashboard | Pesanan | Detail pesanan |
|:---:|:---:|:---:|
| <img src="docs/admin_screen/dashboard.png" width="220"> | <img src="docs/admin_screen/pesanan.png" width="220"> | <img src="docs/admin_screen/detail_pesanan.png" width="220"> |

| Kelola menu | Tambah menu | Kategori |
|:---:|:---:|:---:|
| <img src="docs/admin_screen/menu.png" width="220"> | <img src="docs/admin_screen/tambah_menu.png" width="220"> | <img src="docs/admin_screen/kategori.png" width="220"> |

| Rekening dan QRIS |
|:---:|
| <img src="docs/admin_screen/Rekening.png" width="220"> |

---

## 4. Teknologi

| Bagian | Teknologi |
|---|---|
| Framework | Flutter (Dart SDK `^3.14.0`), Material 3 |
| State management | [`provider`](https://pub.dev/packages/provider) |
| HTTP client | [`http`](https://pub.dev/packages/http) |
| Penyimpanan lokal | [`shared_preferences`](https://pub.dev/packages/shared_preferences) (token dan data sesi) |
| Format tanggal/mata uang | [`intl`](https://pub.dev/packages/intl) (locale `id_ID`, Rupiah) |
| Font | [`google_fonts`](https://pub.dev/packages/google_fonts) (Inter dan Poppins) |
| Unggah gambar | [`image_picker`](https://pub.dev/packages/image_picker) (bukti bayar, foto profil, foto menu, QRIS) |
| Simpan ke galeri | [`gal`](https://pub.dev/packages/gal) (unduh QRIS) |
| Push notification | [`firebase_core`](https://pub.dev/packages/firebase_core), [`firebase_messaging`](https://pub.dev/packages/firebase_messaging) |
| Ikon aplikasi | [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) |
| Backend | Laravel 12 + Sanctum + MySQL (repositori terpisah) |

Warna dan tipografi mengikuti sistem desain pada dokumen perancangan (warna utama biru `#2563EB`).

---

## 5. Prasyarat

- **Flutter SDK** dengan Dart `^3.14.0` (cek: `flutter --version`, `flutter doctor`)
- **Android Studio** atau VS Code dengan plugin Flutter, beserta Android SDK
- **Emulator Android** atau HP Android dengan USB debugging. Untuk menguji push notification, emulator harus bertipe **Google Play** (ada ikon Play Store)
- **Backend SantapKu berjalan** dan sudah di-seed (lihat README backend)

---

## 6. Instalasi dan Menjalankan

```bash
# 1. Clone repositori
git clone https://github.com/frizennwave/santapku_mobile.git
cd santapku_app

# 2. Unduh dependency
flutter pub get

# 3. Pastikan backend berjalan (di repositori backend)
#    sail up -d    (atau: php artisan serve)
#    sail artisan queue:work    (agar notifikasi push terkirim)

# 4. Jalankan aplikasi (emulator atau HP tersambung)
flutter run
```

Untuk HP fisik atau alamat API selain default, lihat [Alamat API](#7-alamat-api).

**Membuat ikon aplikasi** (hanya bila `assets/icon.png` diganti):

```bash
dart run flutter_launcher_icons
```

**Build APK rilis:**

```bash
flutter build apk --release --dart-define=API_URL=http://<alamat-server>/api
```

---

## 7. Alamat API

Alamat API dibaca dari `--dart-define=API_URL` dan ditentukan di `lib/core/config.dart`. Nilai bawaan: `http://10.0.2.2/api`.

| Perangkat | Backend | Nilai `API_URL` |
|---|---|---|
| Emulator Android | Sail (port 80) | `http://10.0.2.2/api` (default) |
| Emulator Android | `php artisan serve` | `http://10.0.2.2:8000/api` |
| HP fisik (satu Wi-Fi) | Sail | `http://<IP-LAN-komputer>/api` |
| HP fisik (satu Wi-Fi) | `php artisan serve --host=0.0.0.0` | `http://<IP-LAN-komputer>:8000/api` |

Contoh:

```bash
flutter run --dart-define=API_URL=http://192.168.1.10/api
```

Catatan penting:

- Semua endpoint berada di bawah `/api` (mis. `POST /api/auth/login`).
- Untuk HP fisik, izinkan port backend di firewall komputer.
- URL gambar dari server dibentuk dari `APP_URL` Laravel (mis. `http://localhost/...`). Aplikasi otomatis mengganti host-nya dengan host dari `API_URL` (fungsi `fixUrl` di `config.dart`), sehingga gambar tetap tampil di emulator/HP. Pastikan `php artisan storage:link` sudah dijalankan di backend.
- Android 9+ memblokir HTTP polos. Untuk development sudah diaktifkan `android:usesCleartextTraffic="true"` di `AndroidManifest.xml`. **Matikan pengaturan ini dan gunakan HTTPS untuk produksi.**

---

## 8. Akun Uji

Tersedia dari seeder backend (hanya untuk development):

| Peran | Email | Password |
|---|---|---|
| Admin | `admin@santapku.id` | `password` |
| User | `rina@gmail.com` | `password` |

Akun user baru juga bisa dibuat dari layar **Daftar**.

---

## 9. Push Notification (FCM)

Aplikasi memakai Firebase Cloud Messaging. Klien sudah terhubung ke proyek Firebase `santapku` (`android/app/google-services.json` dan `lib/firebase_options.dart`).

**Cara kerja:**

1. Setelah login (atau saat aplikasi dibuka dengan sesi tersimpan), aplikasi meminta izin notifikasi lalu mengirim token perangkat ke `POST /api/device-tokens`.
2. Saat status pesanan berubah, backend membuat notifikasi dan mengirim push lewat queue job.
3. Saat logout, token dihapus lewat `DELETE /api/device-tokens` sehingga perangkat tidak menerima push akun lama.
4. Aplikasi di latar belakang atau tertutup: notifikasi muncul di bilah status; mengetuknya membuka detail pesanan (versi user atau admin sesuai peran). Aplikasi terbuka: muncul banner dengan tombol **Lihat**.

Bila Firebase tidak tersedia, aplikasi tetap berjalan normal (hanya tanpa push); notifikasi dalam aplikasi tetap bisa dibaca lewat API.

**Syarat di sisi backend:** `FCM_ENABLED=true`, file service account terpasang di `storage/firebase/`, dan `php artisan queue:work` berjalan (lihat README backend).

**Menghubungkan ulang ke proyek Firebase lain:**

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure        # pilih proyek dan platform Android
```

Perintah ini memperbarui `google-services.json`, `firebase_options.dart`, dan Gradle. Pastikan `applicationId` di `android/app/build.gradle.kts` sama dengan package name Android app di Firebase.

**Cara uji:**

1. Login sebagai user di emulator (Google Play), izinkan notifikasi, tekan **Home**.
2. Dari akun admin (aplikasi atau Postman), terima atau ubah status pesanan user tersebut.
3. Notifikasi muncul di bilah status dalam beberapa detik.

---

## 10. Struktur Proyek

```text
santapku_app/
├── android/                  # Konfigurasi Android (manifest, Gradle, google-services.json)
├── assets/                   # Logo, ikon, logo bank dan QRIS
├── docs/                     # Tangkapan layar untuk README
├── lib/
│   ├── main.dart             # Titik masuk, daftar provider, pemilihan layar berdasar peran
│   ├── firebase_options.dart # Konfigurasi Firebase (hasil flutterfire)
│   ├── core/
│   │   ├── config.dart       # API_URL dan perbaikan host URL gambar
│   │   ├── api_client.dart   # Pembungkus HTTP: token, error, unggah berkas
│   │   ├── push_service.dart # FCM: izin, token, notifikasi, navigasi saat diketuk
│   │   ├── theme.dart        # Warna, tema Material 3, font
│   │   └── formatters.dart   # Rupiah, tanggal, label status
│   ├── models/models.dart    # Model data (User, Item, Cart, Order, Notification, ...)
│   ├── providers/            # State: AuthProvider, CartProvider, NotificationProvider
│   ├── widgets/              # Komponen bersama (logo, kartu menu, chip status, ...)
│   └── screens/
│       ├── (layar peran User)    login, register, home, menu, item_detail, cart,
│       │                         checkout, payment, orders, order_detail,
│       │                         notifications, profile, main_shell, splash
│       └── admin/                admin_shell, admin_dashboard, admin_orders,
│                                 admin_order_detail, admin_menu, item_form,
│                                 categories, payment_accounts
├── pubspec.yaml
└── README.md
```

**Arsitektur singkat:** `ApiClient` (satu instance) menyimpan token Sanctum dan menerjemahkan semua error menjadi `ApiException` dengan pesan siap tampil. `AuthProvider` mengelola sesi dan menentukan layar awal; `CartProvider` dan `NotificationProvider` menyimpan state yang dibagi antarlayar. Layar lain memuat datanya sendiri dari API dan mendukung tarik-untuk-muat-ulang.

---

## 11. Catatan Pengembangan

- **Logo bank di layar rekening.** Logo dipilih dari nama rekening: nama dibuat huruf kecil, awalan "Bank " dibuang, lalu dicocokkan ke `assets/<nama>.png` (mis. "Bank BCA" menjadi `assets/bca.png`). Tersedia: `bca`, `bri`, `bsi`, `jago`, `mandiri`, `seabank`, dan `qris`. Untuk bank baru, tambahkan berkas PNG dengan nama itu di `assets/` lalu daftarkan di bagian `flutter: assets:` pada `pubspec.yaml`.
- **Format API.** Daftar yang dipaginasi berbentuk `data.data` (kecuali notifikasi yang berbentuk paginator di level atas bersama `unread_count`). Pendaftaran membutuhkan `password_confirmation`.
- **Unggah berkas.** Endpoint `PUT/PATCH` yang menerima berkas (profil, menu, rekening) dipanggil dengan `POST` + field `_method`, karena PHP tidak membaca multipart pada metode `PUT/PATCH`.
- **Logout** memakai `POST /api/auth/logout`. Bila server menjawab 401, sesi lokal dibersihkan otomatis dan aplikasi kembali ke layar login.
- **Keamanan.** `google-services.json` dan `firebase_options.dart` adalah konfigurasi klien, bukan rahasia server. Yang **tidak boleh** masuk repositori ini adalah file *service account* Firebase (milik backend) dan berkas `.env` backend.
- **Berkas yang tidak terpakai.** `lib/screens/admin_placeholder_screen.dart` adalah sisa tahap awal dan sudah tidak dipakai; aman dihapus.

---

## 12. Troubleshooting

| Masalah | Solusi |
|---|---|
| `Tidak dapat terhubung ke server` | Backend belum jalan, `API_URL` salah, atau firewall memblokir. Emulator memakai `10.0.2.2`, bukan `localhost` |
| Login berhasil di Postman tetapi gagal di aplikasi | Pastikan alamat memakai awalan `/api` dan skema `http://` yang benar |
| Gambar menu/QRIS tidak tampil | Jalankan `php artisan storage:link` di backend; periksa `API_URL` agar hostnya dapat dijangkau |
| Muncul error 401 berulang | Token kedaluwarsa atau dicabut; login ulang |
| Push notification tidak muncul | Gunakan emulator **Google Play**; pastikan izin notifikasi diberikan, `FCM_ENABLED=true`, dan `queue:work` berjalan; cek tabel `device_tokens` terisi setelah login |
| Brave/emulator: `push service error` | Hanya terjadi di web; di Android pastikan Google Play Services tersedia |
| Build gagal: konflik tipe `TextTheme` | Jangan memakai `GoogleFonts.interTextTheme()` pada versi `google_fonts` yang bergantung `material_ui`; kode ini sudah memakai `fontFamily` |
| Error build Gradle terkait Firebase | Jalankan `flutter clean`, `flutter pub get`, lalu build ulang; pastikan `minSdk` memenuhi syarat Firebase |
| Tombol Unduh QRIS gagal menyimpan | Izinkan akses galeri/penyimpanan saat diminta; periksa izin aplikasi di pengaturan perangkat |
| `flutter pub get` gagal | Pastikan versi Flutter/Dart sesuai (`flutter upgrade`) dan koneksi internet tersedia |

---

## 13. Tim dan Dosen Pengampu

| Nama | NIM | Peran |
|---|---|---|
| Mohamad Rifki Hanifudin | 2495114008 | Backend dan Mobile |
| Muhammad Tanzil Zakaria | 2495114037 | Backend dan Mobile |

**Dosen pengampu:** Edwin Hari Agus Prastyo, S.Kom., M.Kom.

---

<p align="center"><sub>SantapKu • Pesan dulu, santap tanpa antre</sub></p>
