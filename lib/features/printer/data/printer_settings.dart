import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lebar kertas struk thermal. Jumlah karakter per baris untuk font standar.
enum LebarKertas {
  mm58(58, 32),
  mm80(80, 48);

  final int mm;
  final int karakter;
  const LebarKertas(this.mm, this.karakter);

  static LebarKertas dariMm(int? mm) => mm == 80 ? LebarKertas.mm80 : LebarKertas.mm58;
}

class PengaturanPrinter {
  final String? nama;
  final String? mac;
  final LebarKertas lebar;
  final bool autoCetak;

  /// Cetak otomatis aktif sejak awal: kasir biasanya langsung menyerahkan struk setelah pembayaran
  const PengaturanPrinter({this.nama, this.mac, this.lebar = LebarKertas.mm58, this.autoCetak = true});

  bool get adaPrinter => mac != null && mac!.isNotEmpty;

  PengaturanPrinter copyWith({String? nama, String? mac, LebarKertas? lebar, bool? autoCetak}) => PengaturanPrinter(
        nama: nama ?? this.nama,
        mac: mac ?? this.mac,
        lebar: lebar ?? this.lebar,
        autoCetak: autoCetak ?? this.autoCetak,
      );
}

final pengaturanPrinterProvider =
    AsyncNotifierProvider<PengaturanPrinterController, PengaturanPrinter>(PengaturanPrinterController.new);

/// Pengaturan disimpan per perangkat (printer fisik terhubung ke HP/tablet ini)
class PengaturanPrinterController extends AsyncNotifier<PengaturanPrinter> {
  static const _kNama = 'printer_nama';
  static const _kMac = 'printer_mac';
  static const _kLebar = 'printer_lebar_mm';
  static const _kAuto = 'printer_auto_cetak';

  @override
  Future<PengaturanPrinter> build() async {
    final p = await SharedPreferences.getInstance();
    return PengaturanPrinter(
      nama: p.getString(_kNama),
      mac: p.getString(_kMac),
      lebar: LebarKertas.dariMm(p.getInt(_kLebar)),
      autoCetak: p.getBool(_kAuto) ?? true,
    );
  }

  Future<void> pilihPrinter(String nama, String mac) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kNama, nama);
    await p.setString(_kMac, mac);
    state = AsyncData((state.value ?? const PengaturanPrinter()).copyWith(nama: nama, mac: mac));
  }

  Future<void> lepasPrinter() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kNama);
    await p.remove(_kMac);
    final s = state.value ?? const PengaturanPrinter();
    state = AsyncData(PengaturanPrinter(lebar: s.lebar, autoCetak: s.autoCetak));
  }

  Future<void> aturLebar(LebarKertas lebar) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kLebar, lebar.mm);
    state = AsyncData((state.value ?? const PengaturanPrinter()).copyWith(lebar: lebar));
  }

  Future<void> aturAutoCetak(bool nilai) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kAuto, nilai);
    state = AsyncData((state.value ?? const PengaturanPrinter()).copyWith(autoCetak: nilai));
  }
}
