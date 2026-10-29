# DIKA Kasir (dika-mobile)

Aplikasi kasir Android untuk mitra DIKA, pengganti APK lama (Android native) yang source-nya hilang.
Package: `id.selstudio.dikamobile`. Backend: API v2 di `https://dika.siivais.com/api/v2/`
(source di proyek `htdocs/dika/api/v2`).

## Fitur (tahap 1)
- Login kasir (token Bearer, disimpan di secure storage)
- Buka/tutup sesi kasir per shift, ringkasan penjualan per metode bayar
- Kasir: cari produk, filter kategori, stok per outlet, keranjang
- Meja & jumlah tamu, pelanggan, catatan, diskon; pajak & service otomatis dari outlet
- Simpan tagihan (open bill) dengan DP, lanjutkan tagihan, bayar (tunai dengan kembalian / non-tunai)
- Riwayat transaksi lunas per tanggal, detail transaksi
- Ganti password
- Tata letak HP (keranjang di layar terpisah) dan tablet (produk + keranjang berdampingan)

Tahap berikutnya: cetak struk printer Bluetooth (58/80 mm, dipilih di pengaturan), laporan.

## Struktur
```
lib/
  core/       config, network (Dio + token), router (go_router + redirect login/sesi), theme, utils
  features/
    auth/       login, splash, profil
    sesi/       buka/tutup sesi, shift
    pos/        produk, keranjang, bayar, selesai
    transaksi/  tagihan terbuka, riwayat lunas, detail
    akun/       profil, sesi aktif, ganti password
    shell/      navigasi bawah (HP) / rail (tablet)
  shared/     widget bersama
```
State management: Riverpod 3 (`Notifier`/`AsyncNotifier`).

## Menjalankan
```
flutter pub get
flutter run                                   # ke server produksi
flutter run --dart-define=DIKA_HOST=http://10.0.2.2/dika   # ke XAMPP lokal dari emulator
flutter test
flutter build apk --release
```
Harga, pajak, service, dan total selalu dihitung ulang oleh server; angka di aplikasi hanya perkiraan tampilan.
