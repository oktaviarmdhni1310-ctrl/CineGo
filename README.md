# CineGo — Sistem Pemesanan & Validasi Tiket Bioskop

## Tim Pengembang

- [@oktaviarmdhni1310-ctrl](https://github.com/oktaviarmdhni1310-ctrl) - Oktavia Ramadhani
- [@ferbian2410-ctrl](https://github.com/ferbian2410) - Febrian
- [@saabillaa](https://github.com/username-saabillaa) - Sabilla

Dua aplikasi Flutter terpisah yang saling terhubung lewat Wi-Fi:

| Aplikasi | Folder | Peran |
|---|---|---|
| **CineGo Customer** | `cinego_customer/` | Katalog film & detail, registrasi/login, pemesanan kursi, E-Ticket QR, status tervalidasi |
| **CineGo Admin** | `cinego_admin/` | Kelola film, jadwal, harga, data pelanggan, laporan, validasi QR / kode manual, **server sinkronisasi tertanam** |

Aplikasi admin menjalankan server HTTP kecil di dalam aplikasi (port `8080`, cadangan `8081`–`8085`) dan server discovery UDP di port `8087`. Aplikasi pelanggan mencari server itu otomatis, mengirim tiket & pelanggan baru, dan menarik status validasi serta perubahan film setiap beberapa detik.

> **Catatan penting:** server hanya aktif saat aplikasi admin terbuka. Kedua HP harus berada di jaringan yang sama dan tidak dalam isolasi klien (AP isolation).

## Fitur Utama

- Pengunjung bisa melihat film & detail tanpa login; login diperlukan untuk memesan.
- Admin menambah/ubah film (poster dari internet atau unggahan galeri), jadwal, dan harga.
- E-Ticket berisi QR dengan data tiket lengkap yang ditandatangani HMAC; kode manual juga diterima.
- Satu tiket hanya bisa divalidasi sekali; pemindaian kedua ditolak.
- Admin melihat nama pelanggan, film, jadwal, studio/format, kursi, metode bayar, dan total.
- Status pelanggan berubah otomatis menjadi **TERVALIDASI** (QR hilang) setelah admin memvalidasi.
- Film, pelanggan, dan tiket yang dibuat saat offline dikirim ulang saat koneksi kembali.

## Struktur Repository

```text
.
├── README.md                       ← dokumentasi utama (file ini)
├── .gitignore                      ← abaikan build/cache/APK
├── .gitattributes
├── docs/
│   ├── ARSITEKTUR.md               ← komponen, endpoint API, alur sinkronisasi
│   ├── PANDUAN-GITHUB.md           ← langkah commit, push & upload APK
│   └── PANDUAN-SINKRONISASI.md     ← langkah pairing & troubleshooting
├── dist/
│   └── README.md                   ← tautan unduh APK (GitHub Releases)
├── cinego_customer/                ← proyek Flutter pelanggan
│   ├── lib/main.dart
│   ├── lib/src/                    ← api.dart, store.dart, models.dart, ticket_codec.dart, ...
│   ├── lib/src/screens/            ← Beranda, detail film, booking, E-Ticket, Akun, ...
│   ├── lib/src/widgets/            ← poster, ui, server_connect
│   ├── android/  assets/  test/
│   └── pubspec.yaml
└── cinego_admin/                   ← proyek Flutter admin
    ├── lib/main.dart
    ├── lib/src/sync_server.dart    ← server HTTP + UDP discovery
    ├── lib/src/store.dart          ← validasi tiket & impor data
    ├── lib/src/screens/tabs/       ← film, jadwal, harga, pelanggan, laporan, validasi
    ├── android/  assets/  test/
    └── pubspec.yaml
```

## Menjalankan Proyek

Prasyarat: **Flutter 3.35.5** (Dart 3.9.2), Android SDK, dan Java 17 untuk Gradle.

```powershell
# Aplikasi pelanggan
cd cinego_customer
flutter pub get
flutter analyze
flutter test
flutter run                 # atau: flutter build apk --release

# Aplikasi admin
cd ..\cinego_admin
flutter pub get
flutter analyze
flutter test
flutter run                 # atau: flutter build apk --release
```

Hasil build release ada di `build/app/outputs/flutter-apk/app-release.apk` pada masing-masing proyek.

## APK Release

APK siap pasang diunduh dari **GitHub Releases** repositori ini:

- `CineGo-Customer-android-release.apk`
- `CineGo-Admin-android-release.apk`

Lihat `dist/README.md` untuk pola tautan dan hash SHA-256 terbaru. File APK sengaja **tidak disimpan di dalam repository** agar ukuran repo tetap ringan; lampirkan pada Release saat membuat rilis.

Cara menyiapkan repository, commit pertama, push, dan membuat Release ada di [`docs/PANDUAN-GITHUB.md`](docs/PANDUAN-GITHUB.md).

## Uji Cepat Dua HP

1. Buka **CineGo Admin**, masuk ke **Validasi E-Ticket**, pastikan kartu **Server Sinkronisasi** berstatus **AKTIF** dan catat alamat IP Wi-Fi-nya.
2. Buka **CineGo Customer** → Beranda. Jika muncul banner merah, tekan **Hubungkan** → dialog akan mencari server otomatis.
3. Setelah muncul "Terhubung ke …", uji:
   - Tambah film di admin → muncul di Beranda pelanggan (±5 detik).
   - Daftar akun baru di pelanggan → muncul di **Data Pelanggan** admin (±2 detik).
   - Buat tiket → ketik kode di **Validasi E-Ticket** admin → status pelanggan jadi **TERVALIDASI**.

Langkah lengkap dan solusi bila server belum terjangkau ada di [`docs/PANDUAN-SINKRONISASI.md`](docs/PANDUAN-SINKRONISASI.md).

## Pengujian Otomatis

```powershell
cd cinego_customer; flutter test   # API, sinkronisasi toko, codec QR, format
cd cinego_admin;    flutter test   # server HTTP, dedupe pelanggan, validasi sekali pakai
```

CI GitHub (`.github/workflows/flutter_ci.yml`) menjalankan `flutter analyze` dan `flutter test` untuk kedua proyek pada setiap push/pull request.

## Batasan Teknis

- Penyimpanan memakai `SharedPreferences` per perangkat; bukan database pusat.
- Token sinkronisasi `CINEGO-DEMO-2026` hanya untuk demo, bukan autentikasi produksi.
- Traffic HTTP lokal memakai cleartext (`usesCleartextTraffic=true`).
- Untuk produksi, pindahkan data tiket ke backend pusat dengan autentikasi dan HTTPS.

Detail arsitektur ada di [`docs/ARSITEKTUR.md`](docs/ARSITEKTUR.md).
