import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../../core/utils/format.dart';
import '../../auth/data/auth_models.dart';
import '../../pos/data/penjualan_models.dart';
import 'logo_struk.dart';
import 'printer_settings.dart';

enum RataTeks { kiri, tengah }

/// Satu baris pada struk. Dipakai untuk pratinjau layar dan untuk perintah printer.
class BarisStruk {
  final String teks;
  final RataTeks rata;
  final bool tebal;
  final bool besar;

  /// Tinggi dua kali tanpa melebarkan huruf, sehingga tetap muat satu baris penuh (dipakai untuk TOTAL)
  final bool tinggi;

  /// Penanda posisi logo DIKA kecil di kaki struk; bukan baris teks
  final bool logoDika;
  const BarisStruk(this.teks,
      {this.rata = RataTeks.kiri, this.tebal = false, this.besar = false, this.tinggi = false, this.logoDika = false});

  static const penandaLogoDika = BarisStruk('', rata: RataTeks.tengah, logoDika: true);
}

class IsiStruk {
  final Profil profil;
  final Penjualan penjualan;
  final String footer;

  /// Dicetak lagi dari menu Transaksi untuk transaksi yang sudah lunas
  final bool cetakUlang;

  /// Waktu struk dicetak; kosong = sekarang
  final DateTime? waktuCetak;

  const IsiStruk({
    required this.profil,
    required this.penjualan,
    required this.footer,
    this.cetakUlang = false,
    this.waktuCetak,
  });
}

/// Mengubah transaksi menjadi baris-baris struk. Hanya karakter ASCII yang dipakai
/// agar aman di printer thermal murah yang tidak mendukung Unicode.
class StrukBuilder {
  final LebarKertas lebar;
  const StrukBuilder(this.lebar);

  int get _w => lebar.karakter;

  /// Baris khusus pada teks pratinjau yang diganti gambar logo DIKA oleh [KertasStruk]
  static const penandaLogoPratinjau = '\u0001LOGO_DIKA';

  static String ascii(String s) {
    const peta = {'×': 'x', '–': '-', '—': '-', '•': '*', '‘': "'", '’': "'", '“': '"', '”': '"', '…': '...'};
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      if (peta.containsKey(c)) {
        b.write(peta[c]);
      } else if (r >= 32 && r < 127) {
        b.write(c);
      } else if (r == 10 || r == 13 || r == 9) {
        b.write(' ');
      } else {
        b.write('?');
      }
    }
    return b.toString();
  }

  /// Pecah teks panjang per kata menjadi beberapa baris selebar [lebarBaris]
  List<String> bungkus(String teks, [int? lebarBaris]) {
    final maks = lebarBaris ?? _w;
    final hasil = <String>[];
    var baris = '';
    for (var kata in ascii(teks).trim().split(RegExp(r'\s+'))) {
      if (kata.isEmpty) continue;
      while (kata.length > maks) {
        if (baris.isNotEmpty) {
          hasil.add(baris);
          baris = '';
        }
        hasil.add(kata.substring(0, maks));
        kata = kata.substring(maks);
      }
      if (baris.isEmpty) {
        baris = kata;
      } else if (baris.length + 1 + kata.length <= maks) {
        baris += ' $kata';
      } else {
        hasil.add(baris);
        baris = kata;
      }
    }
    if (baris.isNotEmpty) hasil.add(baris);
    return hasil;
  }

  /// "kiri ........ kanan" selebar baris; jika tidak muat, kiri dipotong
  String kiriKanan(String kiri, String kanan) {
    kiri = ascii(kiri);
    kanan = ascii(kanan);
    final ruang = _w - kanan.length - 1;
    if (kiri.length > ruang) kiri = ruang > 0 ? kiri.substring(0, ruang) : '';
    return kiri + ' ' * (_w - kiri.length - kanan.length) + kanan;
  }

  String _garis([String c = '-']) => c * _w;

  List<BarisStruk> bangun(IsiStruk s) {
    final p = s.penjualan;
    final profil = s.profil;
    final b = <BarisStruk>[];

    void tengah(String t, {bool tebal = false, bool besar = false}) {
      // judul besar memakai lebar dua kali sehingga muat setengah jumlah karakter
      for (final l in bungkus(t, besar ? _w ~/ 2 : _w)) {
        b.add(BarisStruk(l, rata: RataTeks.tengah, tebal: tebal, besar: besar));
      }
    }

    void kv(String k, String v) {
      const labelLebar = 9;
      final label = k.padRight(labelLebar);
      final baris = bungkus(v, _w - labelLebar - 2);
      for (var i = 0; i < baris.length; i++) {
        b.add(BarisStruk(i == 0 ? '$label: ${baris[i]}' : '${' ' * labelLebar}  ${baris[i]}'));
      }
    }

    tengah(profil.namaMitra, tebal: true, besar: true);
    if (profil.namaOutlet.isNotEmpty && profil.namaOutlet.toLowerCase() != profil.namaMitra.toLowerCase()) {
      tengah(profil.namaOutlet, tebal: true);
    }
    if ((profil.alamatOutlet ?? '').trim().isNotEmpty) tengah(profil.alamatOutlet!);
    if ((profil.hpOutlet ?? '').trim().isNotEmpty) tengah('Telp/WA ${profil.hpOutlet!.trim()}');
    b.add(BarisStruk(_garis()));

    if (p.lunas) {
      tengah('** LUNAS **', tebal: true);
      if (s.cetakUlang) tengah('- CETAK ULANG -');
    } else {
      tengah('** TAGIHAN **', tebal: true);
      tengah('(belum lunas)');
    }
    b.add(BarisStruk(_garis()));

    kv('Kode', p.kode);
    kv('Tanggal', _tanggal(p.tanggal));
    if ((p.namaPetugas ?? '').isNotEmpty) {
      kv('Kasir', (p.namaShift ?? '').trim().isEmpty ? p.namaPetugas! : '${p.namaPetugas} (${p.namaShift!.trim()})');
    }
    if ((p.meja ?? '').isNotEmpty) kv('Meja', '${p.meja}${p.cover > 0 ? ' (${p.cover} org)' : ''}');
    if ((p.namaPelanggan ?? '').isNotEmpty && p.namaPelanggan != 'ANONIM') kv('Pelanggan', p.namaPelanggan!);
    b.add(BarisStruk(_garis()));

    for (final it in p.items) {
      for (final l in bungkus(it.nama)) {
        b.add(BarisStruk(l));
      }
      final satuan = (it.satuan ?? '').trim();
      b.add(BarisStruk(kiriKanan('  ${angka(it.qty)}${satuan.isEmpty ? '' : ' $satuan'} x ${angka(it.harga)}', angka(it.subtotal))));
    }
    b.add(BarisStruk(_garis()));
    if (p.items.isNotEmpty) {
      final jumlah = p.items.fold<num>(0, (a, it) => a + it.qty);
      b.add(BarisStruk('${p.items.length} jenis, ${angka(jumlah)} barang'));
    }

    b.add(BarisStruk(kiriKanan('Subtotal', angka(p.subtotal))));
    if (p.diskon > 0) b.add(BarisStruk(kiriKanan('Diskon', '-${angka(p.diskon)}')));
    if (p.pajak > 0) b.add(BarisStruk(kiriKanan(labelPersen('Pajak', p.pajakPersen), angka(p.pajak))));
    if (p.service > 0) b.add(BarisStruk(kiriKanan(labelPersen('Service', p.servicePersen), angka(p.service))));
    b.add(BarisStruk(kiriKanan('TOTAL', 'Rp ${angka(p.total)}'), tebal: true, tinggi: true));

    if (p.lunas) {
      if (p.dp > 0) b.add(BarisStruk(kiriKanan('DP (${p.metodeBayarDp ?? '-'})', angka(p.dp))));
      b.add(BarisStruk(kiriKanan('Bayar (${p.metodeBayar ?? '-'})', angka(p.diterima))));
      if (p.kembalian > 0) b.add(BarisStruk(kiriKanan('Kembali', angka(p.kembalian)), tebal: true));
    } else {
      if (p.dp > 0) b.add(BarisStruk(kiriKanan('DP (${p.metodeBayarDp ?? '-'})', angka(p.dp))));
      b.add(BarisStruk(kiriKanan('SISA TAGIHAN', angka(p.sisa)), tebal: true));
    }

    if (p.diskon > 0) {
      b.add(BarisStruk(_garis()));
      tengah('Anda hemat Rp ${angka(p.diskon)}');
    }

    if ((p.catatan ?? '').trim().isNotEmpty) {
      b.add(BarisStruk(_garis()));
      kv('Catatan', p.catatan!);
    }
    b.add(BarisStruk(_garis()));
    footerBaris(s.footer).forEach(tengah);
    b.add(BarisStruk.penandaLogoDika);
    tengah(merekDika);
    tengah('Dicetak ${_waktuCetak(s.waktuCetak ?? DateTime.now())}');
    return b;
  }

  /// Nama aplikasi di kaki struk, di bawah logo DIKA kecil
  static const merekDika = 'DIKA - Digital Kasir';

  /// Footer milik mitra (WiFi, media sosial, ucapan terima kasih, dll.) per baris.
  /// Tulisan "Powered by ..." lama dibuang karena kaki struk sudah memuat [merekDika].
  static List<String> footerBaris(String footer) {
    return footer
        .replaceAll(RegExp(r'[\s.,;:-]*powered\s+by\s+\S+', caseSensitive: false), '')
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  static String _waktuCetak(DateTime t) {
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d2(t.day)}/${d2(t.month)}/${d2(t.year % 100)} ${d2(t.hour)}:${d2(t.minute)}';
  }

  /// Struk uji coba untuk memeriksa lebar kertas dan koneksi printer
  List<BarisStruk> bangunTes(String namaPrinter) => [
        const BarisStruk('TES CETAK', rata: RataTeks.tengah, tebal: true, besar: true),
        BarisStruk(namaPrinter.isEmpty ? 'DIKA Kasir' : ascii(namaPrinter), rata: RataTeks.tengah),
        BarisStruk(_garis()),
        BarisStruk('Kertas ${lebar.mm} mm (${lebar.karakter} karakter)'),
        BarisStruk(_garis('=')),
        BarisStruk(('1234567890' * 5).substring(0, _w)),
        BarisStruk(kiriKanan('Kiri', 'Kanan')),
        BarisStruk(_garis()),
        const BarisStruk('Jika teks terbaca rapi,', rata: RataTeks.tengah),
        const BarisStruk('printer siap dipakai.', rata: RataTeks.tengah),
      ];

  static String _tanggal(String? s) {
    final t = parseTanggal(s);
    if (t == null) return '-';
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${d2(t.day)}/${d2(t.month)}/${t.year} ${d2(t.hour)}:${d2(t.minute)}';
  }

  /// Teks polos untuk pratinjau di layar. Baris besar (lebar 2x di printer) digambarkan
  /// dengan huruf berjarak agar posisinya sama dengan hasil cetak.
  String pratinjau(List<BarisStruk> baris) {
    return baris.map((b) {
      if (b.logoDika) return penandaLogoPratinjau;
      var t = b.teks;
      if (b.besar) {
        final maks = _w ~/ 2;
        if (t.length > maks) t = t.substring(0, maks);
        t = t.split('').join(' ');
      } else if (t.length > _w) {
        t = t.substring(0, _w);
      }
      // semua baris selebar kertas agar potongan teks di sekitar logo DIKA tetap sejajar
      return (b.rata == RataTeks.tengah ? ' ' * ((_w - t.length) ~/ 2) + t : t).padRight(_w);
    }).join('\n');
  }

  /// ESC J n: majukan kertas n titik (8 titik = 1 mm) tanpa mencetak baris kosong penuh
  static List<int> majuTitik(int n) => [0x1B, 0x4A, n];

  /// Perintah ESC/POS siap kirim ke printer
  Future<List<int>> bytes(List<BarisStruk> baris, {LogoStruk? logo, LogoStruk? logoDika}) async {
    final profile = await CapabilityProfile.load();
    final g = Generator(lebar == LebarKertas.mm80 ? PaperSize.mm80 : PaperSize.mm58, profile);
    final out = <int>[...g.reset()];
    if (logo != null) {
      out.addAll(g.imageRaster(logo.bitmap, align: PosAlign.center));
      out.addAll(g.feed(1));
    }
    for (final b in baris) {
      if (b.logoDika) {
        if (logoDika != null) {
          out.addAll(g.imageRaster(logoDika.bitmap, align: PosAlign.center));
          out.addAll(majuTitik(12)); // tanpa jarak, teks berikutnya menimpa bagian bawah logo
        }
        continue;
      }
      out.addAll(g.text(
        ascii(b.teks),
        styles: PosStyles(
          align: b.rata == RataTeks.tengah ? PosAlign.center : PosAlign.left,
          bold: b.tebal,
          width: b.besar ? PosTextSize.size2 : PosTextSize.size1,
          height: b.besar || b.tinggi ? PosTextSize.size2 : PosTextSize.size1,
        ),
      ));
      // printer 58 mm murah (mis. RPP02N) tidak menambah jarak untuk huruf tinggi ganda tanpa lebar ganda,
      // sehingga baris berikutnya menindih; beri jarak kertas tambahan
      if (b.tinggi && !b.besar) out.addAll(majuTitik(16));
    }
    out.addAll(g.feed(3));
    out.addAll(g.cut());
    return out;
  }
}
