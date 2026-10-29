import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../core/error/api_exception.dart';

final printerServiceProvider = Provider<PrinterService>((ref) => PrinterService());

class PrinterException implements PesanSiapTampil {
  final String pesan;
  const PrinterException(this.pesan);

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
  static const _ukuranPaket = 512;

  Future<void> _pastikanIzin() async {
    // Android 12+ meminta izin BLUETOOTH_CONNECT saat runtime; di versi lama langsung granted
    var status = await Permission.bluetoothConnect.status;
    if (!status.isGranted) status = await Permission.bluetoothConnect.request();
    if (status.isPermanentlyDenied) {
      throw const PrinterException('Izin Bluetooth ditolak. Aktifkan di Pengaturan > Aplikasi > DIKA Kasir > Izin.');
    }
    if (!status.isGranted) {
      throw const PrinterException('Izin Bluetooth diperlukan untuk mencetak.');
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrinterException('Bluetooth belum aktif. Nyalakan Bluetooth lalu coba lagi.');
    }
  }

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
      for (var i = 0; i < bytes.length; i += _ukuranPaket) {
        final akhir = i + _ukuranPaket < bytes.length ? i + _ukuranPaket : bytes.length;
        final ok = await PrintBluetoothThermal.writeBytes(bytes.sublist(i, akhir));
        if (!ok) {
          throw const PrinterException('Gagal mengirim data ke printer. Periksa kertas dan koneksi printer.');
        }
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      // beri waktu printer menuntaskan buffer sebelum koneksi ditutup
      await Future<void>.delayed(const Duration(milliseconds: 600));
    } finally {
      await PrintBluetoothThermal.disconnect;
    }
  }
}
