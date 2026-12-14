# Panduan Sinkronisasi Dua Aplikasi

Panduan ini menjelaskan cara menghubungkan **CineGo Customer** dan **CineGo Admin** saat dipasang di dua HP fisik yang berada di Wi-Fi yang sama.

## Syarat

1. Kedua HP tersambung ke **Wi-Fi yang sama** (bukan salah satu memakai data seluler).
2. Aplikasi **admin tetap terbuka** di latar depan. Server dimatikan oleh sistem saat aplikasi ditutup/dibiarkan terlalu lama di latar belakang.
3. Router tidak mengaktifkan **AP isolation / Wireless Isolation** (fitur yang memblokir HP satu menghubungi HP lain).

## Langkah Menghubungkan

1. Di **HP admin**, buka aplikasi CineGo Admin → **Validasi E-Ticket**.
2. Lihat kartu **Server Sinkronisasi**. Pastikan statusnya **AKTIF**.
3. Di kartu itu tampil alamat Wi-Fi, misalnya `http://192.168.1.10:8080`. Salin alamat tersebut dengan mengetuknya.
4. Di **HP pelanggan**, buka aplikasi CineGo Customer:
   - Jika muncul banner merah di Beranda, tekan **Hubungkan**.
   - Atau buka **Akun → Koneksi Server Admin**.
5. Dialog akan otomatis mencari server. Jika tidak ketemu, tekan **Cari Otomatis**, atau tempel alamat IP dari langkah 3 lalu tekan **Hubungkan**.
6. Tunggu sampai muncul pesan **Terhubung ke http://…**. Pesan itu juga melaporkan jumlah tiket dan pelanggan yang dikirim ulang.

## Apa yang Tersinkron

| Data | Arah | Interval |
|---|---|---|
| Film baru/ubah dari admin | Admin → Pelanggan | ±5 detik (juga saat Beranda dibuka) |
| Akun baru dari pelanggan | Pelanggan → Admin | ±2 detik |
| Tiket baru dari pelanggan | Pelanggan → Admin | ±2 detik |
| Status validasi tiket | Admin → Pelanggan | ±2 detik |
| Semua tiket & akun offline | Pelanggan → Admin | Otomatis saat koneksi kembali |

Sinkronisasi berjalan walau pelanggan belum login, sehingga tamu tetap melihat film terbaru.

## Tanda Berhasil

- Admin: menu **Data Pelanggan** menampilkan akun yang baru didaftarkan.
- Pelanggan: film yang ditambahkan admin muncul di Beranda.
- Pelanggan: buat tiket, lalu buka **Validasi E-Ticket** di admin dan ketik kode tiket →(data pelanggan, film, jadwal, studio, kursi) tampil.
- Setelah divalidasi, tiket di pelanggan berubah menjadi **TERVALIDASI** dan QR tidak lagi tampil.
- Kode yang sama divalidasi kedua kali → ditolak sebagai sudah digunakan.

## Memecahkan Masalah

| Gejala | Penyebab umum | Solusi |
|---|---|---|
| "Server admin belum terjangkau" | Alamat tersimpan masih `10.0.2.2`/`localhost` | Gunakan dialog **Hubungkan → Cari Otomatis**, atau tempel IP Wi-Fi dari kartu Server Sinkronisasi |
| Pencarian otomatis tidak menemukan server | Router memblokir broadcast UDP | Biarkan dialog melakukan pemindaian jaringan; pastikan admin terbuka; coba manual IP |
| Tetap tidak terhubung | AP isolation di router | Nyalakan **Hotspot** di HP admin, sambungkan HP pelanggan ke hotspot itu, lalu ulangi langkah 4 |
| Status AKTIF tapi HP lain tidak bisa membuka alamat | HP admin memakai data seluler / IP yang tampil bukan IP Wi-Fi | Pastikan Wi-Fi aktif di kedua HP; alamat yang dipakai harus awalan `192.168.` atau `10.` |
| Admin tidak melihat tiket lama | Tiket dibuat saat server offline | Koneksikan kembali; tombol **Hubungkan** mengirim ulang semua tiket & akun lokal |
| Validasi kode manual gagal | Kode salah ketik | Kode bisa ditulis dengan/spasi/tanda hubung dan huruf kecil; sistem menormalkannya |
| Server OFFLINE | Port 8080–8085 dipakai aplikasi lain | Tutup aplikasi lain, buka ulang CineGo Admin |

## Variasi Lingkungan

- **Emulator Android + admin di komputer yang sama:** gunakan `http://10.0.2.2:8080`.
- **Kedua aplikasi di satu HP:** gunakan `http://127.0.0.1:8080`.
- **Admin di komputer (Windows):** gunakan IP LAN komputer dan izinkan akses port `8080` di Windows Firewall.
- **Dua HP fisik:** gunakan alamat IP Wi-Fi HP admin, **bukan** `localhost` dan **bukan** `10.0.2.2`.

## Catatan

QR berisi data tiket lengkap bertanda tangan, jadi validasi tetap dapat dilakukan dengan memindai QR walaupun server belum terhubung. Namun status tervalidasi baru tampil di HP pelanggan setelah kedua aplikasi terhubung kembali.
