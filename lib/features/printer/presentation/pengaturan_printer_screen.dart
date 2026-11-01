import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/api_exception.dart';
import '../../../shared/widgets/status_view.dart';
import '../data/logo_struk.dart';
import '../data/printer_service.dart';
import '../data/printer_settings.dart';
import '../data/struk_builder.dart';
import 'cetak_struk.dart';

class PengaturanPrinterScreen extends ConsumerStatefulWidget {
  const PengaturanPrinterScreen({super.key});

  @override
  ConsumerState<PengaturanPrinterScreen> createState() => _PengaturanPrinterScreenState();
}

class _PengaturanPrinterScreenState extends ConsumerState<PengaturanPrinterScreen> {
  bool _mencetak = false;

  Future<void> _pilihPrinter() async {
    final dipilih = await showModalBottomSheet<PerangkatBluetooth>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _DaftarPerangkat(),
    );
    if (dipilih != null) {
      await ref.read(pengaturanPrinterProvider.notifier).pilihPrinter(dipilih.nama, dipilih.mac);
    }
  }

  Future<void> _cetakTes(PengaturanPrinter s) async {
    setState(() => _mencetak = true);
    try {
      final b = StrukBuilder(s.lebar);
      final logo = await ref.read(logoStrukProvider(s.lebar).future);
      await ref.read(printerServiceProvider).cetak(s.mac!, await b.bytes(b.bangunTes(s.nama ?? ''), logo: logo));
      if (mounted) tampilPesan(context, 'Perintah cetak terkirim');
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _mencetak = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(pengaturanPrinterProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Printer Struk')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (s) {
          final builder = StrukBuilder(s.lebar);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: Icon(s.adaPrinter ? Icons.print : Icons.print_disabled_outlined,
                          color: s.adaPrinter ? scheme.primary : scheme.outline),
                      title: Text(s.adaPrinter ? (s.nama ?? 'Printer') : 'Belum ada printer'),
                      subtitle: Text(s.adaPrinter ? s.mac! : 'Pasangkan printer di Pengaturan Bluetooth HP, lalu pilih di sini.'),
                      trailing: s.adaPrinter
                          ? IconButton(
                              tooltip: 'Lepas printer',
                              icon: const Icon(Icons.link_off),
                              onPressed: () => ref.read(pengaturanPrinterProvider.notifier).lepasPrinter(),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pilihPrinter,
                    icon: const Icon(Icons.bluetooth_searching),
                    label: Text(s.adaPrinter ? 'Ganti printer' : 'Pilih printer Bluetooth'),
                  ),
                  const SizedBox(height: 24),
                  Text('Lebar kertas', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<LebarKertas>(
                    segments: const [
                      ButtonSegment(value: LebarKertas.mm58, label: Text('58 mm'), icon: Icon(Icons.receipt_outlined)),
                      ButtonSegment(value: LebarKertas.mm80, label: Text('80 mm'), icon: Icon(Icons.receipt_long_outlined)),
                    ],
                    selected: {s.lebar},
                    onSelectionChanged: (v) => ref.read(pengaturanPrinterProvider.notifier).aturLebar(v.first),
                  ),
                  const SizedBox(height: 4),
                  Text('${s.lebar.karakter} karakter per baris', style: TextStyle(color: scheme.outline, fontSize: 12)),
                  const SizedBox(height: 16),
                  Card(
                    child: SwitchListTile(
                      title: const Text('Cetak otomatis'),
                      subtitle: const Text('Langsung cetak struk setelah pembayaran berhasil'),
                      value: s.autoCetak,
                      onChanged: s.adaPrinter ? (v) => ref.read(pengaturanPrinterProvider.notifier).aturAutoCetak(v) : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: s.adaPrinter && !_mencetak ? () => _cetakTes(s) : null,
                    icon: _mencetak
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.print_outlined),
                    label: const Text('Cetak tes'),
                  ),
                  const SizedBox(height: 24),
                  Text('Contoh tampilan', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Center(
                    child: KertasStruk(
                      teks: builder.pratinjau(builder.bangunTes(s.nama ?? '')),
                      karakter: s.lebar.karakter,
                      logo: ref.watch(logoStrukProvider(s.lebar)).value,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DaftarPerangkat extends ConsumerStatefulWidget {
  const _DaftarPerangkat();

  @override
  ConsumerState<_DaftarPerangkat> createState() => _DaftarPerangkatState();
}

class _DaftarPerangkatState extends ConsumerState<_DaftarPerangkat> with WidgetsBindingObserver {
  late Future<List<PerangkatBluetooth>> _daftar = _muat();

  /// Siaran status Bluetooth dari Android. Android butuh 1-2 detik untuk menyala setelah "Izinkan",
  /// dan Bluetooth bisa juga dinyalakan dari panel cepat; begitu benar-benar menyala, daftar dimuat ulang.
  StreamSubscription<bool>? _statusBt;

  Future<List<PerangkatBluetooth>> _muat() => ref.read(printerServiceProvider).daftarTerpasang();

  void _muatUlang() {
    if (!mounted) return;
    // badan setState harus blok: bentuk panah mengembalikan Future dan Flutter menolaknya (daftar tidak diperbarui)
    setState(() {
      _daftar = _muat();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _statusBt = ref.read(printerServiceProvider).perubahanBluetooth().listen((_) => _muatUlang(), onError: (_) {});
  }

  @override
  void dispose() {
    _statusBt?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // kembali dari Pengaturan (menyalakan Bluetooth, memasangkan printer, memberi izin): muat ulang otomatis
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _muatUlang();
  }

  // setelah dialog ditutup, siaran status Bluetooth yang memuat ulang daftar begitu benar-benar menyala
  Future<void> _nyalakanBluetooth() => ref.read(printerServiceProvider).mintaNyalakanBluetooth();

  /// Tombol tindakan sesuai penyebab, ditambah "Coba lagi" untuk kasus lain
  Widget _tindakan(Object galat) {
    final layanan = ref.read(printerServiceProvider);
    final masalah = galat is PrinterException ? galat.masalah : MasalahPrinter.lainnya;
    final utama = switch (masalah) {
      MasalahPrinter.bluetoothMati =>
        FilledButton.icon(onPressed: _nyalakanBluetooth, icon: const Icon(Icons.bluetooth), label: const Text('Nyalakan Bluetooth')),
      MasalahPrinter.izinPermanen =>
        FilledButton.icon(onPressed: layanan.bukaPengaturanIzin, icon: const Icon(Icons.settings), label: const Text('Buka Pengaturan Izin')),
      MasalahPrinter.izinDitolak =>
        FilledButton.icon(onPressed: _muatUlang, icon: const Icon(Icons.lock_open), label: const Text('Izinkan Perangkat Sekitar')),
      MasalahPrinter.lainnya => FilledButton.icon(onPressed: _muatUlang, icon: const Icon(Icons.refresh), label: const Text('Coba lagi')),
    };
    return _Pesan(
      ikon: masalah == MasalahPrinter.bluetoothMati ? Icons.bluetooth_disabled : Icons.error_outline,
      pesan: pesanError(galat),
      tombol: [utama],
    );
  }

  @override
  Widget build(BuildContext context) {
    final layanan = ref.read(printerServiceProvider);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Printer yang sudah dipasangkan', style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<PerangkatBluetooth>>(
              future: _daftar,
              builder: (_, s) {
                // saat memuat ulang FutureBuilder masih menyimpan galat lama; tampilkan indikator agar tombol tidak terkesan mati
                if (s.connectionState != ConnectionState.done) return const LoadingView();
                if (s.hasError) return _tindakan(s.error!);
                final list = s.data!;
                if (list.isEmpty) {
                  return _Pesan(
                    ikon: Icons.bluetooth_searching,
                    pesan: 'Belum ada perangkat yang dipasangkan.\nPasangkan printer di Pengaturan Bluetooth (PIN umumnya 0000 atau 1234), lalu kembali ke sini.',
                    tombol: [
                      FilledButton.icon(
                        onPressed: layanan.bukaPengaturanBluetooth,
                        icon: const Icon(Icons.settings_bluetooth),
                        label: const Text('Buka Pengaturan Bluetooth'),
                      ),
                      OutlinedButton.icon(onPressed: _muatUlang, icon: const Icon(Icons.refresh), label: const Text('Muat ulang')),
                    ],
                  );
                }
                return ListView(
                  children: [
                    for (final d in list) ...[
                      ListTile(
                        leading: const Icon(Icons.print_outlined),
                        title: Text(d.nama),
                        subtitle: Text(d.mac),
                        onTap: () => Navigator.pop(context, d),
                      ),
                      const Divider(height: 1),
                    ],
                    // printer belum ada di daftar: pasangkan dulu tanpa menutup lembar ini
                    ListTile(
                      leading: const Icon(Icons.add_link),
                      title: const Text('Printer tidak ada di daftar?'),
                      subtitle: const Text('Pasangkan di Pengaturan Bluetooth, daftar dimuat ulang otomatis.'),
                      onTap: layanan.bukaPengaturanBluetooth,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Pesan di tengah lembar dengan ikon dan satu atau beberapa tombol tindakan
class _Pesan extends StatelessWidget {
  final IconData ikon;
  final String pesan;
  final List<Widget> tombol;
  const _Pesan({required this.ikon, required this.pesan, required this.tombol});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            for (final t in tombol) Padding(padding: const EdgeInsets.only(bottom: 8), child: t),
          ],
        ),
      ),
    );
  }
}
