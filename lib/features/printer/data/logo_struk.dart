import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../../core/config/app_config.dart';
import '../../auth/presentation/auth_controller.dart';
import 'printer_settings.dart';

/// Logo mitra yang sudah diubah menjadi bitmap hitam-putih siap cetak thermal
class LogoStruk {
  final img.Image bitmap;
  final Uint8List png;
  const LogoStruk(this.bitmap, this.png);

  static LogoStruk? dariPng(Uint8List? png) {
    if (png == null) return null;
    final bitmap = img.decodePng(png);
    return bitmap == null ? null : LogoStruk(bitmap, png);
  }
}

/// Lebar logo (dalam titik printer) per ukuran kertas. Area cetak 58 mm = 384 titik, 80 mm = 576 titik.
/// Harus kelipatan 8: pustaka esc_pos_utils_plus 2.0.4 error pada lebar gambar bukan kelipatan 8.
int lebarLogoDots(LebarKertas lebar) => lebar == LebarKertas.mm80 ? 240 : 176;

/// Ubah gambar apa pun (PNG/JPG) menjadi PNG hitam-putih selebar [lebar] titik.
/// Transparansi diratakan ke putih, kontras diregangkan, lalu didither (Floyd-Steinberg)
/// agar foto tetap terbaca di printer yang hanya punya titik hitam/putih.
/// Mengembalikan null jika data bukan gambar. Fungsi murni sehingga bisa dijalankan lewat `compute`.
Uint8List? olahLogoKePng(({Uint8List data, int lebar}) masukan) {
  final asli = img.decodeImage(masukan.data);
  if (asli == null || asli.width == 0 || asli.height == 0) return null;

  final lebar = asli.width < masukan.lebar ? asli.width : masukan.lebar;
  var tinggi = (asli.height * lebar / asli.width).round();
  // logo terlalu tinggi memboroskan kertas
  final maksTinggi = (masukan.lebar * 0.9).round();
  var kecil = img.copyResize(asli, width: lebar, interpolation: img.Interpolation.average);
  if (tinggi > maksTinggi) {
    final lebarBaru = (lebar * maksTinggi / tinggi).round();
    kecil = img.copyResize(asli, width: lebarBaru, height: maksTinggi, interpolation: img.Interpolation.average);
    tinggi = maksTinggi;
  }

  // kanvas dilebarkan ke kelipatan 8 (bantalan putih di kiri-kanan), lihat catatan pada lebarLogoDots
  final h = kecil.height;
  final w = (kecil.width + 7) ~/ 8 * 8;
  final putih = img.Image(width: w, height: h, numChannels: 3);
  img.fill(putih, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(putih, kecil, dstX: (w - kecil.width) ~/ 2);

  // skala abu-abu + regangkan kontras
  final abu = List<double>.filled(w * h, 0);
  var min = 255.0, max = 0.0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = putih.getPixel(x, y);
      final g = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      abu[y * w + x] = g;
      if (g < min) min = g;
      if (g > max) max = g;
    }
  }
  final rentang = max - min;
  if (rentang > 8) {
    for (var i = 0; i < abu.length; i++) {
      abu[i] = (abu[i] - min) * 255 / rentang;
    }
  }

  // Floyd-Steinberg
  final hasil = img.Image(width: w, height: h, numChannels: 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final lama = abu[y * w + x];
      final baru = lama < 128 ? 0.0 : 255.0;
      final galat = lama - baru;
      hasil.setPixelRgb(x, y, baru.toInt(), baru.toInt(), baru.toInt());
      if (x + 1 < w) abu[y * w + x + 1] += galat * 7 / 16;
      if (y + 1 < h) {
        if (x > 0) abu[(y + 1) * w + x - 1] += galat * 3 / 16;
        abu[(y + 1) * w + x] += galat * 5 / 16;
        if (x + 1 < w) abu[(y + 1) * w + x + 1] += galat * 1 / 16;
      }
    }
  }
  return Uint8List.fromList(img.encodePng(hasil));
}

/// Lebar logo DIKA kecil di kaki struk (kelipatan 8, lihat [lebarLogoDots])
int lebarLogoDikaDots(LebarKertas lebar) => lebar == LebarKertas.mm80 ? 72 : 56;

/// Logo kecil berwarna datar (seperti logo DIKA) menjadi siluet hitam-putih tegas tanpa dithering:
/// di ukuran beberapa milimeter, titik-titik gradasi membuat logo tampak seperti noda.
/// Piksel berwarna (lebih gelap dari [ambang]) menjadi hitam, latar dan transparansi menjadi putih.
Uint8List? olahLogoTegasKePng(({Uint8List data, int lebar}) masukan, {int ambang = 230}) {
  final asli = img.decodeImage(masukan.data);
  if (asli == null || asli.width == 0 || asli.height == 0) return null;
  final lebar = asli.width < masukan.lebar ? asli.width : masukan.lebar;
  final kecil = img.copyResize(asli, width: lebar, interpolation: img.Interpolation.average);
  final w = (kecil.width + 7) ~/ 8 * 8;
  final hasil = img.Image(width: w, height: kecil.height, numChannels: 3);
  img.fill(hasil, color: img.ColorRgb8(255, 255, 255));
  final dx = (w - kecil.width) ~/ 2;
  for (var y = 0; y < kecil.height; y++) {
    for (var x = 0; x < kecil.width; x++) {
      final p = kecil.getPixel(x, y);
      final a = p.maxChannelValue == 0 ? 1.0 : p.a / p.maxChannelValue;
      // ratakan transparansi ke putih sebelum dibandingkan dengan ambang
      final g = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b) * a + 255 * (1 - a);
      if (g < ambang) hasil.setPixelRgb(x + dx, y, 0, 0, 0);
    }
  }
  return Uint8List.fromList(img.encodePng(hasil));
}

/// Logo DIKA untuk kaki struk, dari aset aplikasi sehingga tetap tercetak walau offline
final logoDikaProvider = FutureProvider.family<LogoStruk?, LebarKertas>((ref, lebar) async {
  try {
    final aset = await rootBundle.load('assets/images/logo_dika.png');
    final data = aset.buffer.asUint8List(aset.offsetInBytes, aset.lengthInBytes);
    final png = await compute(olahLogoTegasKePng, (data: data, lebar: lebarLogoDikaDots(lebar)));
    return LogoStruk.dariPng(png);
  } catch (_) {
    return null;
  }
});

/// Logo bawaan sistem (ikon pengguna) tidak layak dicetak
bool logoBisaDicetak(String? path) {
  if (path == null) return false;
  final p = path.trim().toLowerCase();
  return p.isNotEmpty && !p.endsWith('/user.png') && p != 'user.png';
}

/// Logo mitra untuk struk. Diunduh sekali per ukuran kertas lalu disimpan di memori;
/// jika gagal diunduh (offline, file hilang) hasilnya null dan struk dicetak tanpa logo.
final logoStrukProvider = FutureProvider.family<LogoStruk?, LebarKertas>((ref, lebar) async {
  final path = ref.watch(authControllerProvider.select((s) => s.value?.logoMitra));
  if (!logoBisaDicetak(path)) return null;
  try {
    final res = await Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      responseType: ResponseType.bytes,
    )).get<List<int>>(AppConfig.fileBaseUrl + Uri.encodeFull(path!));
    final data = Uint8List.fromList(res.data ?? const []);
    final png = await compute(olahLogoKePng, (data: data, lebar: lebarLogoDots(lebar)));
    return LogoStruk.dariPng(png);
  } catch (_) {
    return null;
  }
});
