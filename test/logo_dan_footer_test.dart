import 'dart:typed_data';

import 'package:dikamobile/features/printer/data/logo_struk.dart';
import 'package:dikamobile/features/printer/data/printer_settings.dart';
import 'package:dikamobile/features/printer/data/struk_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Gambar uji: gradasi horizontal hitam -> putih, opsional dengan sisi kiri transparan
Uint8List _gradasi({int w = 400, int h = 300, bool transparan = false}) {
  final im = img.Image(width: w, height: h, numChannels: 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final v = w == 1 ? 128 : (x * 255 / (w - 1)).round();
      im.setPixelRgba(x, y, v, v, v, transparan && x < w ~/ 2 ? 0 : 255);
    }
  }
  return Uint8List.fromList(img.encodePng(im));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('footer', () {
    test('tulisan Powered by lama diganti, ucapan mitra dipertahankan', () {
      expect(StrukBuilder.footerBaris('Terima kasih atas kunjungan anda. Powered by pantautoko.id'), [
        'Terima kasih atas kunjungan anda',
        'Powered by dika.siivais.com',
      ]);
    });

    test('footer tanpa Powered by atau kosong tetap ditutup domain DIKA', () {
      expect(StrukBuilder.footerBaris('Terima kasih\nSampai jumpa'), ['Terima kasih', 'Sampai jumpa', 'Powered by dika.siivais.com']);
      expect(StrukBuilder.footerBaris(''), ['Powered by dika.siivais.com']);
      expect(StrukBuilder.footerBaris('powered by Pantautoko.ID'), ['Powered by dika.siivais.com']);
    });
  });

  group('logo', () {
    test('hasil olah hanya hitam/putih, selebar maksimal area logo, dan seimbang', () {
      final png = olahLogoKePng((data: _gradasi(), lebar: lebarLogoDots(LebarKertas.mm58)))!;
      final hasil = img.decodePng(png)!;
      expect(hasil.width, lebarLogoDots(LebarKertas.mm58));
      expect(hasil.height, lessThanOrEqualTo((lebarLogoDots(LebarKertas.mm58) * 0.9).round()));
      var hitam = 0;
      for (final p in hasil) {
        expect(p.r == 0 || p.r == 255, isTrue);
        expect(p.r == p.g && p.g == p.b, isTrue);
        if (p.r == 0) hitam++;
      }
      // gradasi 0..255 harus menghasilkan sekitar separuh titik hitam
      final rasio = hitam / (hasil.width * hasil.height);
      expect(rasio, inInclusiveRange(0.4, 0.6));
    });

    test('gambar kecil tidak diperbesar dan transparansi menjadi putih', () {
      final png = olahLogoKePng((data: _gradasi(w: 100, h: 100, transparan: true), lebar: 176))!;
      final hasil = img.decodePng(png)!;
      expect(hasil.width, 104); // 100 dibulatkan ke kelipatan 8, bukan diperbesar
      // sisi kiri transparan -> putih, tidak ada titik hitam di sana
      for (var y = 0; y < hasil.height; y++) {
        for (var x = 0; x < 45; x++) {
          expect(hasil.getPixel(x, y).r, 255);
        }
      }
    });

    test('logo sangat tinggi dibatasi tingginya', () {
      final hasil = img.decodePng(olahLogoKePng((data: _gradasi(w: 100, h: 900), lebar: 176))!)!;
      expect(hasil.height, lessThanOrEqualTo(158));
    });

    test('lebar hasil selalu kelipatan 8 untuk berbagai ukuran gambar', () {
      for (final (w, h) in [(37, 50), (333, 100), (500, 321), (1, 1), (176, 176), (999, 20)]) {
        for (final lebar in LebarKertas.values) {
          final hasil = img.decodePng(olahLogoKePng((data: _gradasi(w: w, h: h), lebar: lebarLogoDots(lebar)))!)!;
          expect(hasil.width % 8, 0, reason: '${w}x$h pada ${lebar.mm} mm');
        }
      }
    });

    test('data yang bukan gambar menghasilkan null', () {
      expect(olahLogoKePng((data: Uint8List.fromList([1, 2, 3, 4]), lebar: 180)), isNull);
    });

    test('logo bawaan sistem (user.png) tidak dicetak', () {
      expect(logoBisaDicetak('foto_user/user.png'), isFalse);
      expect(logoBisaDicetak(null), isFalse);
      expect(logoBisaDicetak(''), isFalse);
      expect(logoBisaDicetak('foto_user/uji_logo_mitra.jpg'), isTrue);
    });

    test('perintah cetak berisi bitmap raster (GS v 0) tepat sebelum teks pertama', () async {
      final png = olahLogoKePng((data: _gradasi(), lebar: lebarLogoDots(LebarKertas.mm58)))!;
      final logo = LogoStruk.dariPng(png)!;
      final b = StrukBuilder(LebarKertas.mm58);
      final tanpa = await b.bytes([const BarisStruk('A')]);
      final dengan = await b.bytes([const BarisStruk('A')], logo: logo);
      expect(dengan.length, greaterThan(tanpa.length + (logo.bitmap.width ~/ 8) * logo.bitmap.height));
      // GS v 0 = 0x1D 0x76 0x30
      bool ada(List<int> d) {
        for (var i = 0; i < d.length - 2; i++) {
          if (d[i] == 0x1D && d[i + 1] == 0x76 && d[i + 2] == 0x30) return true;
        }
        return false;
      }

      expect(ada(dengan), isTrue);
      expect(ada(tanpa), isFalse);
    });
  });
}
