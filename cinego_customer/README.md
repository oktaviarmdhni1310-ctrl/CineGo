# CineGo Customer

Aplikasi Flutter untuk pelanggan bioskop: katalog & detail film, registrasi/login, pemesanan kursi, E-Ticket QR, dan status validasi tiket.

Bagian dari repository CineGo. Lihat [README utama](../README.md), [arsitektur](../docs/ARSITEKTUR.md), dan [panduan sinkronisasi](../docs/PANDUAN-SINKRONISASI.md).

## Menjalankan

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Build APK release:

```powershell
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

Aplikasi ini tidak memiliki menu admin. Untuk memesan, pengguna harus login; pengunjung tetap bisa melihat film dan detailnya.
