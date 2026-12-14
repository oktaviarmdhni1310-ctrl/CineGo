# APK Release CineGo

File APK sengaja tidak disimpan di repository (lihat `.gitignore` → `dist/*.apk`). Unggah keduanya sebagai **GitHub Release** agar tautan unduh stabil dan repo tetap ringan.

| File | Ukuran | SHA-256 |
|---|---|---|
| `CineGo-Customer-android-release.apk` | 50.715.883 bytes | `003862879d4771c5d6bfb19f68285ae78394fd8e7972d1c5a83564804fac712b` |
| `CineGo-Admin-android-release.apk` | 67.818.991 bytes | `7ac69ed31abe3adc6cf2e016e373f7c631c66721e1718b269c37afaeafa3a648` |

## Membuat Release

1. Push kode ke GitHub.
2. Di halaman repo, buka **Releases → Draft a new release**.
3. Isi tag, misalnya `v1.0.0`, dan judul `CineGo v1.0.0`.
4. Pada bagian **Attach binaries**, unggah kedua file APK di atas.
5. Tekan **Publish release**.

Setelah itu tautan unduh berbentuk:

```text
https://github.com/<USER>/<REPO>/releases/latest/download/CineGo-Customer-android-release.apk
https://github.com/<USER>/<REPO>/releases/latest/download/CineGo-Admin-android-release.apk
```

Ganti `<USER>/<REPO>` dengan nama akun dan repo GitHub Anda, lalu tempel tautan itu ke `README.md` bagian **APK Release**.

## Jika APK tetap ingin disimpan di repo

Hapus baris `dist/*.apk` dari `.gitignore`, atau tambahkan paksa:

```powershell
git add -f dist\CineGo-Customer-android-release.apk dist\CineGo-Admin-android-release.apk
```

Perlu diingat: total ukuran sekitar 118 MB dan GitHub akan memberi peringatan untuk file di atas 50 MB.
