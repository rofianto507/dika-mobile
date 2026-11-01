import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../core/error/api_exception.dart';

final printerServiceProvider = Provider<PrinterService>((ref) => PrinterService());

/// Penyebab kegagalan yang bisa dipulihkan pengguna; menentukan tombol tindakan yang ditawarkan
enum MasalahPrinter { lainnya, izinDitolak, izinPermanen, bluetoothMati }

class PrinterException implements PesanSiapTampil {
  final String pesan;
  final MasalahPrinter masalah;
  const PrinterException(this.pesan, [this.masalah = MasalahPrinter.lainnya]);

  @override
  String get pesanTampil => pesan;

  @override
  String toString() => pesan;
}

class PerangkatBluetooth {
  final String nama;
  final String mac;
  const PerangkatBluetooth(this.nama, this.mac);
}

/// Pembungkus plugin printer Bluetooth (Bluetooth klasik, printer harus sudah di-pair
/// lewat Pengaturan Bluetooth Android). Semua kegagalan dilempar sebagai [PrinterException]
/// dengan pesan yang bisa langsung ditampilkan.
class PrinterService {
  /// Izin runtime Android 12+ ("Perangkat sekitar"). Plugin printer mewajibkan keduanya: tanpa SCAN,
  /// status Bluetooth pun dilaporkan mati. Di Android 11 ke bawah keduanya langsung dianggap diberikan.
  static const _izinBluetooth = [Permission.bluetoothConnect, Permission.bluetoothScan];

  Future<void> _pastikanIzin() async {
    var status = await _izinBluetooth.request();
    final belum = _izinBluetooth.where((p) => !(status[p]?.isGranted ?? false)).toList();
    if (belum.isNotEmpty) {
      if (belum.any((p) => status[p]?.isPermanentlyDenied ?? false)) {
        throw const PrinterException(
            'Izin "Perangkat sekitar" ditolak. Buka Pengaturan izin aplikasi, lalu izinkan Perangkat sekitar.',
            MasalahPrinter.izinPermanen);
      }
      throw const PrinterException(
          'Izin "Perangkat sekitar" diperlukan untuk terhubung ke printer Bluetooth.', MasalahPrinter.izinDitolak);
    }
    // izin sudah lengkap, sehingga jawaban "tidak aktif" di sini benar-benar berarti Bluetooth HP mati
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrinterException('Bluetooth HP sedang mati. Nyalakan Bluetooth untuk memakai printer.', MasalahPrinter.bluetoothMati);
    }
  }

  static const _kanal = MethodChannel('dika/bluetooth');

  /// Tampilkan dialog resmi Android untuk menyalakan Bluetooth. true bila pengguna menyalakannya.
  Future<bool> mintaNyalakanBluetooth() async {
    try {
      return await _kanal.invokeMethod<bool>('mintaNyalakan') ?? false;
    } on Exception {
      return false;
    }
  }

  /// Buka Pengaturan Bluetooth HP (untuk memasangkan printer)
  Future<void> bukaPengaturanBluetooth() async {
    try {
      await _kanal.invokeMethod<bool>('bukaPengaturan');
    } on Exception {
      // tidak ada tindakan cadangan
    }
  }

  static const _statusBluetooth = EventChannel('dika/bluetooth/status');

  /// Perubahan status Bluetooth HP dari siaran resmi Android: true saat sudah menyala penuh, false saat mati.
  /// Mencakup dialog "Nyalakan Bluetooth" maupun panel cepat.
  Stream<bool> perubahanBluetooth() => _statusBluetooth.receiveBroadcastStream().map((e) => e == true);

  /// Buka halaman izin aplikasi (izin "Perangkat sekitar" yang ditolak permanen)
  Future<void> bukaPengaturanIzin() => openAppSettings();

  Future<List<PerangkatBluetooth>> daftarTerpasang() async {
    await _pastikanIzin();
    final list = await PrintBluetoothThermal.pairedBluetooths;
    return [for (final d in list) PerangkatBluetooth(d.name, d.macAdress)];
  }

  Future<void> _sambung(String mac) async {
    if (await PrintBluetoothThermal.connectionStatus) return;
    var ok = false;
    for (var i = 0; i < 2 && !ok; i++) {
      ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      if (!ok) await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    if (!ok) {
      throw const PrinterException('Tidak dapat terhubung ke printer. Pastikan printer menyala, dekat, dan tidak dipakai perangkat lain.');
    }
  }

  /// Kirim [bytes] ke printer bermac [mac]. Koneksi diputus setelah selesai agar printer
  /// bisa dipakai perangkat lain dan tidak menyisakan koneksi basi.
  Future<void> cetak(String mac, List<int> bytes) async {
    await _pastikanIzin();
    await _sambung(mac);
    try {
      // Kirim sekali jalan. Plugin print_bluetooth_thermal 1.2.5 (Android) menyisipkan '\n' (0x0A) di depan
      // SETIAP panggilan writeBytes; bila data dipecah menjadi beberapa panggilan, LF itu terselip di tengah
      // gambar raster (gambar bergeser, byte gambar tercetak sebagai karakter acak) dan di tengah baris teks.
      // Satu panggilan hanya menambah satu LF di awal, sebelum ESC @, sehingga tidak berpengaruh.
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) {
        throw const PrinterException('Gagal mengirim data ke printer. Periksa kertas dan koneksi printer.');
      }
      // beri waktu data terkirim dan dicetak sebelum koneksi ditutup (struk berlogo lebih besar)
      await Future<void>.delayed(Duration(milliseconds: 800 + bytes.length ~/ 10));
    } finally {
      await PrintBluetoothThermal.disconnect;
    }
  }
}
