# Materi Listing Google Play — DIKA Kasir (id-ID)

Semua teks mengikuti fitur yang benar-benar ada di aplikasi. Deskripsi yang tidak sesuai isi aplikasi adalah alasan
penolakan nomor satu (kebijakan Metadata). Jangan menambah klaim seperti "terbaik", "#1", atau harga.

## Informasi dasar
| Kolom | Isi | Batas |
|---|---|---|
| Nama aplikasi | **DIKA Kasir** (10) | 30 |
| Deskripsi singkat | **Kasir untuk usaha Anda: buka sesi, catat penjualan, dan cetak struk Bluetooth.** (78) | 80 |
| Kategori | Bisnis (Business) | |
| Tag | Kasir, Point of Sale, Toko | maks 5 |
| Email kontak | selstudiojember@gmail.com | wajib |
| Situs web | https://dika.siivais.com/dukungan | opsional |
| Kebijakan privasi | https://dika.siivais.com/kebijakan-privasi | wajib |
| Penghapusan akun (web) | https://dika.siivais.com/hapus-akun | wajib (Data safety) |
| Harga | Gratis, tanpa iklan, tanpa pembelian dalam aplikasi | |
| Pengembang | CV Sel Studio | harus sama dengan kebijakan privasi |

## Deskripsi lengkap (≤ 4000 karakter)
```
DIKA Kasir adalah aplikasi kasir (point of sale) untuk karyawan toko, kafe, dan usaha lain yang memakai sistem DIKA. Buka sesi, catat penjualan, terima pembayaran, dan cetak struk lewat printer Bluetooth, langsung dari HP atau tablet Android.

PENTING: DIKA Kasir dipakai bersama sistem DIKA milik pemilik usaha. Akun kasir dibuat oleh pemilik usaha lewat situs DIKA (dika.siivais.com); aplikasi ini tidak membuka pendaftaran sendiri. Tanpa akun dari pemilik usaha, aplikasi tidak dapat dipakai.

FITUR UTAMA

Sesi dan shift
Buka sesi di awal bertugas dan tutup di akhir untuk mendapat ringkasan penjualan. Sesi yang lupa ditutup diberi peringatan, lalu ditutup otomatis setelah 18 jam agar laporan tidak bercampur antar hari.

Penjualan
Cari produk, pilih kategori, atur jumlah, tambahkan catatan, pilih meja atau pelanggan, dan beri diskon. Pajak dan biaya layanan mengikuti pengaturan outlet dan ditampilkan lengkap dengan persentasenya.

Simpan tagihan dan pembayaran
Simpan tagihan (termasuk uang muka) lalu lanjutkan nanti. Bayar tunai atau non-tunai; kembalian dihitung otomatis.

Riwayat transaksi
Lihat daftar dan rincian transaksi, termasuk status lunas atau masih terbuka.

Cetak struk Bluetooth
Cetak struk ke printer thermal 58 mm atau 80 mm yang sudah dipasangkan, lengkap dengan logo usaha. Pilih printer di menu Akun.

Akun
Ganti password, lihat kebijakan privasi, dan hapus akun langsung dari aplikasi.

PRIVASI
• Tidak ada iklan dan tidak ada pelacak pihak ketiga.
• Aplikasi tidak meminta lokasi, kontak, kamera, atau galeri.
• Izin Bluetooth hanya dipakai untuk terhubung ke printer struk Anda.
• Kebijakan Privasi: https://dika.siivais.com/kebijakan-privasi
• Hapus akun: dari menu Akun di aplikasi atau https://dika.siivais.com/hapus-akun

BUTUH BANTUAN?
Kunjungi https://dika.siivais.com/dukungan atau hubungi selstudiojember@gmail.com.

DIKA dikembangkan oleh CV Sel Studio.
```

## Catatan rilis pertama (maks 500 karakter)
```
Rilis pertama DIKA Kasir: buka/tutup sesi dengan peringatan batas durasi, penjualan, simpan tagihan dan DP, pembayaran tunai/non-tunai, riwayat transaksi, cetak struk Bluetooth 58/80 mm, ganti password, dan hapus akun.
```

## Grafis
| Aset | Syarat Play | File |
|---|---|---|
| Ikon | PNG 512×512, ≤1 MB | `graphics/ikon-512.png` ✔ |
| Feature graphic | 1024×500, tanpa alpha | `graphics/feature-graphic-1024x500.png` ✔ |
| Screenshot HP | 2–8 gambar, sisi 320–3840 px, rasio maks 2:1 | **Tugas Anda** (lihat panduan rilis, Tahap 6) |
| Screenshot tablet 7"/10" | opsional, disarankan | opsional |

Buat ulang ikon dan feature graphic: `python scripts/gen_playstore_graphics.py`.

## Content rating (kuesioner IARC)
Kategori *Utility/Productivity*. Jawab **Tidak** untuk kekerasan, seksual, bahasa kasar, zat terlarang, judi, dan konten
buatan pengguna yang dibagikan publik. Tidak ada berbagi lokasi, tidak ada interaksi antar pengguna. Perkiraan hasil:
**Semua usia (3+)**. Target audience tetap **18+** (aplikasi usaha, bukan untuk anak).

## Data safety — jawaban
Pertanyaan awal:
- *Does your app collect or share any of the required user data types?* **Ya**
- *Is all of the user data collected by your app encrypted in transit?* **Ya** (HTTPS)
- *Do you provide a way for users to request that their data be deleted?* **Ya** — URL: https://dika.siivais.com/hapus-akun
- *Account creation:* akun dibuat oleh pemilik usaha di luar aplikasi (login dengan username dan password). Aplikasi
  tetap menyediakan penghapusan akun di dalam aplikasi dan lewat web.

| Tipe data (kategori Play) | Dikumpulkan | Dibagikan | Tujuan | Wajib/Opsional |
|---|---|---|---|---|
| Nama (Personal info › Name) — nama kasir dan nama pelanggan yang dimasukkan mitra | Ya | Tidak | Fungsi aplikasi, Manajemen akun | Wajib (kasir), opsional (pelanggan) |
| User ID (Personal info › User IDs) — username | Ya | Tidak | Manajemen akun | Wajib |
| Nomor telepon (Personal info › Phone number) — nomor HP pelanggan yang dimasukkan mitra | Ya | Tidak | Fungsi aplikasi | Opsional |
| Alamat (Personal info › Address) — alamat pelanggan yang dimasukkan mitra | Ya | Tidak | Fungsi aplikasi | Opsional |
| Riwayat pembelian (Financial info › Purchase history) — transaksi penjualan toko | Ya | Tidak | Fungsi aplikasi | Wajib |
| Foto (Photos) — foto profil kasir, hanya ditampilkan | Ya | Tidak | Fungsi aplikasi | Opsional |

Tidak dikumpulkan: lokasi, kontak, pesan, audio, video, riwayat web, aktivitas aplikasi untuk analitik, ID perangkat
iklan, data kesehatan. Tidak ada data yang **dijual**, dan tidak ada yang **dibagikan** ke pihak ketiga selain penyedia
hosting yang memproses atas nama pengembang.

Catatan: data pelanggan (nama, HP, alamat) dimasukkan oleh pemilik usaha lewat situs DIKA dan hanya *ditampilkan*
kepada kasir di aplikasi; dicantumkan di sini agar konservatif.

## Deklarasi izin
| Izin | Alasan | Formulir khusus? |
|---|---|---|
| INTERNET | Akses server DIKA | Tidak |
| BLUETOOTH_CONNECT | Terhubung ke printer struk yang sudah dipasangkan (Android 12+) | Tidak |
| BLUETOOTH, BLUETOOTH_ADMIN (maxSdk 30) | Printer Bluetooth pada Android 11 ke bawah | Tidak |

Izin **BLUETOOTH_SCAN** dari plugin sengaja dibuang di manifest (`tools:node="remove"`) karena aplikasi hanya memilih
printer dari daftar perangkat yang sudah dipasangkan. Periksa lagi di merged manifest sebelum upload:
`build\app\intermediates\merged_manifests\release\processReleaseManifest\AndroidManifest.xml`.

## Alasan penolakan yang paling sering — dan antisipasi
| Penolakan | Antisipasi di DIKA |
|---|---|
| Reviewer tidak bisa login | Akun uji di *App access* (lihat panduan Tahap 5); mitra uji harus **aktif** |
| Data safety tidak sesuai perilaku aplikasi | Tabel di atas + kebijakan privasi yang sama |
| Tidak ada penghapusan akun | Ada di aplikasi (Akun › Hapus Akun) dan web (/hapus-akun) |
| Kebijakan privasi tidak bisa dibuka / nama pengembang beda | Uji URL tanpa login; nama pengembang "CV Sel Studio" di semua tempat |
| Screenshot/deskripsi menyesatkan | UI asli dan data demo, tanpa klaim superlatif |
| Crash saat dibuka | Uji build rilis di HP asli; cek *Pre-launch report* |
