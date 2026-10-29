import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../../core/config/app_config.dart';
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
  const BarisStruk(this.teks, {this.rata = RataTeks.kiri, this.tebal = false, this.besar = false});
}

class IsiStruk {
  final Profil profil;
  final Penjualan penjualan;
  final String footer;

  const IsiStruk({required this.profil, required this.penjualan, required this.footer});
}

/// Mengubah transaksi menjadi baris-baris struk. Hanya karakter ASCII yang dipakai
/// agar aman di printer thermal murah yang tidak mendukung Unicode.
class StrukBuilder {
  final LebarKertas lebar;
  const StrukBuilder(this.lebar);

  int get _w => lebar.karakter;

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
    b.add(BarisStruk(_garis()));

    if (!p.lunas) {
      tengah('** TAGIHAN **', tebal: true);
      tengah('(belum lunas)');
      b.add(BarisStruk(_garis()));
    }

    kv('Kode', p.kode);
    kv('Tanggal', _tanggal(p.tanggal));
    if ((p.namaPetugas ?? '').isNotEmpty) kv('Kasir', p.namaPetugas!);
    if ((p.meja ?? '').isNotEmpty) kv('Meja', '${p.meja}${p.cover > 0 ? ' (${p.cover} org)' : ''}');
    if ((p.namaPelanggan ?? '').isNotEmpty && p.namaPelanggan != 'ANONIM') kv('Pelanggan', p.namaPelanggan!);
    b.add(BarisStruk(_garis()));

    for (final it in p.items) {
      for (final l in bungkus(it.nama)) {
        b.add(BarisStruk(l));
      }
      b.add(BarisStruk(kiriKanan('  ${angka(it.qty)} x ${angka(it.harga)}', angka(it.subtotal))));
    }
    b.add(BarisStruk(_garis()));

    b.add(BarisStruk(kiriKanan('Subtotal', angka(p.subtotal))));
    if (p.diskon > 0) b.add(BarisStruk(kiriKanan('Diskon', '-${angka(p.diskon)}')));
    if (p.pajak > 0) b.add(BarisStruk(kiriKanan(labelPersen('Pajak', p.pajakPersen), angka(p.pajak))));
    if (p.service > 0) b.add(BarisStruk(kiriKanan(labelPersen('Service', p.servicePersen), angka(p.service))));
    b.add(BarisStruk(kiriKanan('TOTAL', angka(p.total)), tebal: true));

    if (p.lunas) {
      if (p.dp > 0) b.add(BarisStruk(kiriKanan('DP (${p.metodeBayarDp ?? '-'})', angka(p.dp))));
      b.add(BarisStruk(kiriKanan('Bayar (${p.metodeBayar ?? '-'})', angka(p.diterima))));
      if (p.kembalian > 0) b.add(BarisStruk(kiriKanan('Kembali', angka(p.kembalian)), tebal: true));
    } else {
      if (p.dp > 0) b.add(BarisStruk(kiriKanan('DP (${p.metodeBayarDp ?? '-'})', angka(p.dp))));
      b.add(BarisStruk(kiriKanan('SISA TAGIHAN', angka(p.sisa)), tebal: true));
    }

    if ((p.catatan ?? '').trim().isNotEmpty) {
      b.add(BarisStruk(_garis()));
      kv('Catatan', p.catatan!);
    }
    b.add(BarisStruk(_garis()));
    footerBaris(s.footer).forEach(tengah);
    return b;
  }

  /// Footer dari server tanpa tulisan "Powered by ..." lama, lalu ditutup dengan
  /// "Powered by dika.siivais.com". Ucapan terima kasih milik mitra tetap dipertahankan.
  static List<String> footerBaris(String footer) {
    final bersih = footer
        .replaceAll(RegExp(r'[\s.,;:-]*powered\s+by\s+\S+', caseSensitive: false), '')
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty);
    return [...bersih, 'Powered by ${AppConfig.domainResmi}'];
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
      var t = b.teks;
      if (b.besar) {
        final maks = _w ~/ 2;
        if (t.length > maks) t = t.substring(0, maks);
        t = t.split('').join(' ');
      } else if (t.length > _w) {
        t = t.substring(0, _w);
      }
      return b.rata == RataTeks.tengah ? ' ' * ((_w - t.length) ~/ 2) + t : t;
    }).join('\n');
  }

  /// Perintah ESC/POS siap kirim ke printer
  Future<List<int>> bytes(List<BarisStruk> baris, {LogoStruk? logo}) async {
    final profile = await CapabilityProfile.load();
    final g = Generator(lebar == LebarKertas.mm80 ? PaperSize.mm80 : PaperSize.mm58, profile);
    final out = <int>[...g.reset()];
    if (logo != null) {
      out.addAll(g.imageRaster(logo.bitmap, align: PosAlign.center));
      out.addAll(g.feed(1));
    }
    for (final b in baris) {
      out.addAll(g.text(
        ascii(b.teks),
        styles: PosStyles(
          align: b.rata == RataTeks.tengah ? PosAlign.center : PosAlign.left,
          bold: b.tebal,
          width: b.besar ? PosTextSize.size2 : PosTextSize.size1,
          height: b.besar ? PosTextSize.size2 : PosTextSize.size1,
        ),
      ));
    }
    out.addAll(g.feed(3));
    out.addAll(g.cut());
    return out;
  }
}
