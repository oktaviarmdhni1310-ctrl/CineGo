# Panduan Upload Proyek CineGo ke GitHub

Folder proyek sudah diinisialisasi sebagai repository Git dengan cabang `main`. Yang tersisa hanyalah identitas Git, commit pertama, remote, dan push.

## 1. Siapkan identitas Git (sekali saja)

```powershell
git config --global user.name "Nama Anda"
git config --global user.email "email@anda.com"
```

Cek dengan:

```powershell
git config --get user.name
git config --get user.email
```

## 2. Buat repository kosong di GitHub

1. Buka <https://github.com/new>.
2. Isi **Repository name**, misalnya `cinego`.
3. Pilih **Public** atau **Private**.
4. **Jangan** centang *Add a README file*, *Add .gitignore*, atau *Add a license* — semua sudah ada di folder lokal.
5. Klik **Create repository**.
6. Salin URL repository, misalnya `https://github.com/<USER>/cinego.git`.

## 3. Commit dan push dari komputer

Jalankan di folder utama proyek (`...\OPENCODE PROJECT`):

```powershell
git add .
git commit -m "Initial commit: CineGo customer and admin apps"
git remote add origin https://github.com/<USER>/<REPO>.git
git branch -M main
git push -u origin main
```

Ganti `<USER>/<REPO>` dengan akun dan nama repository Anda. Jika remote sudah pernah ditambahkan:

```powershell
git remote set-url origin https://github.com/<USER>/<REPO>.git
```

Cek hasil:

```powershell
git status
git log --oneline
```

## 4. Alternatif memakai GitHub Desktop

1. Buka GitHub Desktop → **File → Add Local Repository**.
2. Pilih folder `...\OPENCODE PROJECT`.
3. Isi ringkasan commit, tekan **Commit to main**.
4. Tekan **Publish repository**, pilih akun dan nama repository, lalu **Publish**.

## 5. Unggah APK ke GitHub Releases

1. Di halaman repository, buka **Releases → Draft a new release**.
2. Buat tag baru, misalnya `v1.0.0`, dan judul `CineGo v1.0.0`.
3. Pada **Attach binaries**, unggah:
   - `dist/CineGo-Customer-android-release.apk`
   - `dist/CineGo-Admin-android-release.apk`
4. Tekan **Publish release**.
5. Salin tautan `.../releases/latest/download/<nama file>.apk` dan tempel ke bagian **APK Release** di `README.md`, lalu commit lagi:

```powershell
git add README.md
git commit -m "docs: tautan unduh APK rilis"
git push
```

## 6. Yang sengaja tidak dimasukkan repository

| Item | Alasan |
|---|---|
| `build/`, `.dart_tool/`, `.flutter-plugins-dependencies` | Hasil build & cache, bisa dibuat ulang |
| `.idea/`, `*.iml`, `.vscode/` | Pengaturan IDE personal |
| `android/local.properties`, `android/key.properties` | Path lokal & rahasia signing |
| `dist/*.apk` | Ukuran besar; diunggah lewat Releases |

Semua sudah ada di `.gitignore`. Jika terlanjur ter-commit:

```powershell
git rm --cached dist\CineGo-Admin-android-release.apk
git commit -m "chore: hapus APK dari repository"
git push
```

Jika justru ingin menyertakan APK di repository, hapus baris `dist/*.apk` dari `.gitignore` atau paksa:

```powershell
git add -f dist\CineGo-Customer-android-release.apk dist\CineGo-Admin-android-release.apk
```

## 7. Perintah yang sering dipakai

```powershell
git status                      # lihat perubahan
git add .                       # simpan semua perubahan ke staging
git commit -m "pesan commit"    # buat commit
git push                        # kirim ke GitHub
git pull                        # ambil perubahan terbaru
git log --oneline               # riwayat commit
```

Setiap push akan menjalankan CI di `.github/workflows/flutter_ci.yml` yang memeriksa `flutter analyze` dan `flutter test` untuk kedua aplikasi.
