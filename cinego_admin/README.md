# CineGo Admin

Aplikasi Flutter untuk admin bioskop: kelola film, jadwal, harga, data pelanggan, laporan, validasi E-Ticket (QR/kode manual), dan **server sinkronisasi tertanam** untuk aplikasi pelanggan.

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

Server sinkronisasi (HTTP `8080`–`8085`, UDP `8087`) aktif selama aplikasi terbuka. Alamat IP yang harus dipakai pelanggan tampil di menu **Validasi E-Ticket → Server Sinkronisasi**.
