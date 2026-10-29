# Panduan Rilis DIKA Kasir ke Google Play — Step by Step

Status per 2026-10-29. `[x]` = sudah disiapkan di repo/server, `[ ]` = tugas Anda.
Dirujuk dari pengalaman rilis Tarombo (`D:\FLUT\TaromboMobile\playstore`).

## Tahap 0 — Akun & prasyarat
- [ ] **Akun Google Play Console** (biaya sekali bayar US$25). Nama pengembang di semua tempat: **CV Sel Studio**.
- [ ] **Jenis akun.** Bila memakai akun **Organisasi** (butuh nomor D-U-N-S, verifikasi bisa berhari-hari): bebas syarat
      uji tertutup. Bila akun **Personal** (dibuat setelah 13 Nov 2023): Google mewajibkan **closed test dengan minimal
      12 tester selama 14 hari berturut-turut** sebelum boleh mengajukan produksi; jumlah tester tidak boleh turun di
      bawah 12 selama periode itu. Aturan ini sering berubah — cek di Play Console › Dashboard.
- [x] Application ID `id.selstudio.dikamobile`. **Tidak bisa diubah setelah dipublikasikan.**
- [x] **Target SDK 36** (Android 16) — syarat Play untuk aplikasi baru dan pembaruan (batas 31 Agustus 2026).
- [x] Aplikasi 64-bit (Flutter arm64) dan `minSdk 24`.
- [x] Nama aplikasi di perangkat: **DIKA Kasir**.

## Tahap 1 — Kunci penandatangan
Play memakai **Play App Signing**: Anda menandatangani AAB dengan *upload key*, Google memegang kunci rilis.
- [x] Upload key: `D:\FLUT\dika-release.jks` (alias `dika`), password di `android/key.properties` (di-ignore git).
- [ ] **Cadangkan** `.jks` dan passwordnya di tempat aman (password manager / drive terenkripsi) — jangan di repo.
      Bila hilang, Anda harus meminta reset upload key lewat Google.
- [x] Build rilis menolak berjalan tanpa `key.properties` (tidak mungkin menandatangani dengan kunci debug).
- [ ] Jangan memakai keystore proyek lain (`upload-keystore.jks` milik Tarombo).

## Tahap 2 — Build AAB
```powershell
cd D:\FLUT\dika-mobile
flutter clean
flutter pub get
flutter build appbundle --release
```
Hasil: `build\app\outputs\bundle\release\app-release.aab` (salin ke `release\DIKA-Kasir-<versi>.aab`).
- Versi di `pubspec.yaml`: `1.2.0+3` → `1.2.0` nama versi, `+3` = **versionCode**. Setiap upload ke Play harus
  menaikkan angka setelah `+`.
- Server API default `https://dika.siivais.com` (`lib/core/config/app_config.dart`); tidak perlu `--dart-define`.
- **Uji build rilis di HP asli** (`flutter build apk --release`, pasang, coba login, buka sesi, jual, cetak struk,
  hapus akun) sebelum upload.

## Tahap 3 — Halaman web & kebijakan (semuanya di https://dika.siivais.com)
| Item | URL | Status |
|---|---|---|
| Kebijakan Privasi | https://dika.siivais.com/kebijakan-privasi | [x] live |
| Hapus Akun (web, wajib untuk Data safety) | https://dika.siivais.com/hapus-akun | [x] live, formulir mencatat permintaan |
| Dukungan | https://dika.siivais.com/dukungan | [x] live |
| Hapus akun di dalam aplikasi | Akun › Hapus Akun | [x] ada (kasir langsung; pemilik usaha dicatat) |
| Memproses permintaan | Back-office › Master Data › **Permintaan Hapus Akun** (super admin) | [x] ada |

Pastikan ketiga URL bisa dibuka **tanpa login** dari HP sebelum mengisi formulir Play Console.
- [ ] Pantau menu *Permintaan Hapus Akun* secara berkala; janji di kebijakan privasi: maksimal **30 hari**.

## Tahap 4 — Akun uji untuk reviewer (App access)
Aplikasi butuh login, jadi reviewer harus bisa masuk. Play Console › *App content › App access* → "All or some
functionality is restricted", isi username, password, dan petunjuk.
- [ ] Gunakan mitra uji (`MITRA UJI SEL`, harus **aktif**) dan akun kasir uji. **Ganti password kasir uji dengan
      password yang kuat** sebelum dikirim ke Google, dan jangan mengubah/menghapus akun itu selama masa review.
- [ ] Pastikan outlet uji punya produk, shift, dan metode bayar agar semua layar terisi.
- [ ] Petunjuk untuk reviewer: *"Login dengan username/password di atas, buka sesi (pilih shift), tambahkan produk ke
      keranjang, bayar tunai. Izin Bluetooth hanya untuk printer struk dan opsional."*
- [ ] Kredensial hanya diketik di Play Console — **jangan ditulis di repo**.

## Tahap 5 — Grafis dan screenshot
| Aset | Syarat Play | File |
|---|---|---|
| Ikon | PNG 512×512, ≤1 MB | `playstore/graphics/ikon-512.png` ✔ |
| Feature graphic | 1024×500, tanpa alpha | `playstore/graphics/feature-graphic-1024x500.png` ✔ |
| Screenshot HP | 2–8 gambar, sisi 320–3840 px, rasio maks 2:1 | **Tugas Anda** |

Buat ulang: `python scripts/gen_playstore_graphics.py`.

### Screenshot (ambil dari aplikasi rilis di HP asli, akun mitra uji)
Rekomendasi 1080×2400, urutan: (1) login, (2) buka sesi/pilih shift, (3) layar kasir dengan produk, (4) keranjang,
(5) pembayaran, (6) struk/selesai, (7) riwayat transaksi, (8) layar Akun (menampilkan Kebijakan Privasi dan Hapus Akun).
Pengambilan lewat adb: `adb exec-out screencap -p > s1.png`.
- **Pakai data demo** (produk dan pelanggan contoh); jangan tampilkan data usaha atau pelanggan sungguhan.
- Tanpa notifikasi pribadi di bilah status; tampilkan UI asli, tanpa logo Play/Google/Android dan tanpa klaim seperti "#1".

## Tahap 6 — Isi Play Console
Buat aplikasi: bahasa default **Indonesia (id-ID)**, jenis *App*, *Free*.

**A. Dashboard › "Set up your app"** — detail isian di `02-listing.md`:
1. App access (Tahap 4)
2. Ads → *Tidak ada iklan*
3. Content rating (kuesioner IARC)
4. Target audience → **18+**
5. Data safety (tabel di `02-listing.md`; isi URL hapus akun)
6. Government apps → Bukan · Financial features → Tidak ada · Health → Tidak ada · News → Bukan
7. Privacy policy URL

**B. Main store listing** — teks dan grafis dari `02-listing.md`.

**C. Release** — mulai dari *Testing › Internal testing*: unggah AAB, tambahkan email Anda sebagai tester, pasang lewat
link, uji. Lanjut ke *Closed testing* (akun Personal: 12 tester × 14 hari) lalu *Production › Create release*.
Pada upload pertama, terima **Play App Signing**.

## Tahap 7 — Pengajuan dan setelah itu
- Review pertama biasanya 1–7 hari (bisa lebih untuk akun baru).
- Periksa *Policy status* dan email Play Console; bila ditolak, perbaiki sesuai alasan lalu kirim ulang.
- Tiap pembaruan: naikkan `versionCode`, build AAB, upload, tulis catatan rilis.
- Cek *Pre-launch report* untuk crash dan masalah aksesibilitas.

## Daftar cek sebelum menekan "Send for review"
- [ ] AAB ditandatangani upload key dan versionCode benar
- [ ] Build rilis diuji di HP asli: login, buka sesi, jual, cetak struk, ganti password, hapus akun
- [ ] 3 URL (privasi, hapus akun, dukungan) terbuka tanpa login
- [ ] Nama pengembang konsisten: CV Sel Studio (Play Console, kebijakan privasi, listing)
- [ ] Akun reviewer berfungsi, mitra uji aktif, password kuat
- [ ] Screenshot memakai data demo
- [ ] Data safety cocok dengan perilaku aplikasi dan kebijakan privasi
- [ ] Cadangan `dika-release.jks` tersimpan aman
