# Arsitektur CineGo

## Gambaran Komponen

| Komponen | Lokasi | Tanggung jawab |
|---|---|---|
| Aplikasi pelanggan | `cinego_customer/lib/` | UI katalog, pemesanan, E-Ticket, penyimpanan lokal, klien API |
| Aplikasi admin | `cinego_admin/lib/` | UI back-office, validasi, penyimpanan lokal, **server sinkronisasi** |
| Server HTTP | `cinego_admin/lib/src/sync_server.dart` | Endpoint REST untuk tiket, film, dan pelanggan |
| Discovery UDP | `cinego_admin/lib/src/sync_server.dart` | Balas siaran `CINEGO-DISCOVER` dengan alamat LAN |
| `CustomerStore` | `cinego_customer/lib/src/store.dart` | Antrean unggah, penggabungan data, polling status |
| `AppStore` | `cinego_admin/lib/src/store.dart` | Sumber kebenaran status tiket (active/done) |
| `ticket_codec.dart` | kedua proyek | Encode/decode QR bertanda tangan HMAC-SHA256 |

Semua data disimpan lokal dengan `SharedPreferences`. Tidak ada database/cloud: aplikasi admin bertindak sebagai server sementara bagi aplikasi pelanggan.

## Alur Sinkronisasi

```mermaid
sequenceDiagram
    participant A as Aplikasi Admin
    participant C as Aplikasi Pelanggan

    A->>A: Start HttpServer :8080-8085 + UDP :8087
    C->>A: UDP broadcast CINEGO-DISCOVER (tiap subnet Wi-Fi)
    A-->>C: CINEGO-SERVER:http://IP:8080
    C->>C: Simpan alamat server

    C->>A: POST /api/customers (akun baru / offline)
    C->>A: POST /api/tickets (tiket baru / offline)
    A->>C: GET /api/tickets (status active/done)
    A->>C: GET /api/movies (film baru)
    A->>C: GET /api/customers (gabung, tanpa duplikat)

    Note over A: Admin memindai QR / mengetik kode
    A->>A: validateTicket() → status "done"
    C->>A: GET /api/tickets (polling ±2 detik)
    A-->>C: status "done"
    C->>C: Tampilkan TERVALIDASI, QR disembunyikan
```

Jika discovery UDP gagal (router memblokir broadcast), pelanggan melakukan pemindaian rentang `/24` pada port `8080`–`8085` dan memeriksa `/health` sebelum memakai alamat yang ditemukan.

## Endpoint Server Admin

Semua endpoint kecuali `/health` memerlukan header `X-CineGo-Token: CINEGO-DEMO-2026`.

| Method | Path | Keterangan |
|---|---|---|
| `GET` | `/health`, `/api/health` | Pemeriksaan hidup; body mengandung `cinego-sync` (tanpa token) |
| `GET` | `/api/movies` | Daftar film untuk katalog pelanggan |
| `GET` | `/api/customers` | Daftar pelanggan yang sudah terdaftar |
| `POST` | `/api/customers` | Impor/perbarui pelanggan (dedupe by email/telepon) |
| `GET` | `/api/tickets` | Semua tiket beserta statusnya |
| `POST` | `/api/tickets` | Impor tiket baru; tiket yang sudah `done` tetap `done` |
| `GET` | `/api/tickets/<kode>` | Ambil satu tiket berdasarkan kode |
| `POST` | `/api/tickets/<kode>/validate` | Validasi tiket; keduanya dipakai oleh UI admin |

Kode tiket dinormalisasi (huruf besar, spasi/tanda baca dibuang) sebelum dicocokkan, sehingga input manual tetap toleran terhadap format.

## Format QR dan Validasi Sekali Pakai

```text
CINEGO1:<base64url(json tiket)>.<HMAC-SHA256>
```

JSON memuat kode, pelanggan, film, jadwal, studio/format, kursi, metode bayar, dan total. Tanda tangan HMAC memungkinkan admin mengenali tiket walaupun server sedang tidak terhubung; data yang diubah ditolak.

Status tiket:

- `active` → belum dipakai, QR masih tampil.
- `done` → sudah divalidasi, QR hilang, pemindaian berikutnya ditolak.

Server adalah sumber status utama. Validasi yang terjadi saat QR-path dipakai akan tersinkron kembali ketika koneksi pulih.

## Konfigurasi Jaringan

| Item | Nilai |
|---|---|
| Port HTTP | `8080`, fallback `8081`–`8085` |
| Port discovery UDP | `8087` |
| Token demo | `CINEGO-DEMO-2026` |
| Alamat valid untuk HP lain | IP Wi-Fi, mis. `http://192.168.1.10:8080` |
| Alamat khusus emulator | `http://10.0.2.2:8080` |
| Alamat khusus HP yang sama | `http://127.0.0.1:8080` |

`localhost` dan `10.0.2.2` **tidak** berlaku untuk dua HP fisik yang berbeda.

## Pengujian Otomatis

| File | Yang diuji |
|---|---|
| `cinego_admin/test/sync_server_test.dart` | Endpoint HTTP, single-use tiket, film & pelanggan |
| `cinego_admin/test/customer_sync_test.dart` | Dedupe pelanggan |
| `cinego_admin/test/sync_flow_test.dart` | QR bertanda tangan & validasi sekali pakai |
| `cinego_customer/test/api_test.dart` | Klien HTTP tiket & pelanggan |
| `cinego_customer/test/store_sync_test.dart` | Unggah ulang tiket offline |
| `cinego_customer/test/ticket_codec_test.dart` | QR payload & penolakan tamper |

Jalankan dengan `flutter test` di masing-masing folder proyek.
