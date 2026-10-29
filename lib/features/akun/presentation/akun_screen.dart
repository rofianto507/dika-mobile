import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/versi_app.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../pos/presentation/keranjang_controller.dart';
import '../../printer/data/printer_settings.dart';
import '../../sesi/data/sesi_models.dart';
import '../../sesi/presentation/sesi_controller.dart';
import 'buka_tautan.dart';

class AkunScreen extends ConsumerWidget {
  const AkunScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(authControllerProvider).value;
    final sesi = ref.watch(sesiControllerProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: RefreshIndicator(
            onRefresh: () => ref.read(sesiControllerProvider.notifier).segarkan(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text((profil?.nama ?? '?').substring(0, 1).toUpperCase())),
                    title: Text(profil?.nama ?? '-'),
                    subtitle: Text('@${profil?.username ?? ''}\n${profil?.namaOutlet ?? ''} • ${profil?.namaMitra ?? ''}'),
                    isThreeLine: true,
                  ),
                ),
                const SizedBox(height: 16),
                if (sesi != null) _KartuSesi(sesi: sesi),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      Consumer(
                        builder: (context, ref, _) {
                          final p = ref.watch(pengaturanPrinterProvider).value;
                          return ListTile(
                            leading: const Icon(Icons.print_outlined),
                            title: const Text('Printer struk'),
                            subtitle: Text(p == null || !p.adaPrinter ? 'Belum diatur' : '${p.nama} • ${p.lebar.mm} mm'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/printer'),
                          );
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.lock_reset),
                        title: const Text('Ganti password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/ganti-password'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Kebijakan privasi'),
                        trailing: const Icon(Icons.open_in_new, size: 18),
                        onTap: () => bukaTautan(context, AppConfig.urlKebijakanPrivasi),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
                        title: Text('Hapus akun', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/hapus-akun'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
                        title: Text('Keluar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        onTap: () async {
                          if (await konfirmasi(context, judul: 'Keluar?', pesan: 'Sesi kasir tetap terbuka sampai Anda menutupnya.', ya: 'Keluar')) {
                            ref.read(authControllerProvider.notifier).logout();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(AppConfig.appName,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                const VersiApp(),
                const SizedBox(height: 2),
                Text(AppConfig.host.replaceFirst('https://', ''),
                    textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuSesi extends ConsumerWidget {
  final Sesi sesi;
  const _KartuSesi({required this.sesi});

  Future<void> _tutup(BuildContext context, WidgetRef ref) async {
    if (!ref.read(keranjangProvider).kosong) {
      tampilPesan(context, 'Selesaikan atau simpan keranjang terlebih dahulu', error: true);
      return;
    }
    final ok = await konfirmasi(context, judul: 'Tutup sesi?', pesan: 'Sesi ${sesi.kode} akan ditutup.', ya: 'Tutup Sesi');
    if (!ok || !context.mounted) return;
    try {
      final hasil = await ref.read(sesiControllerProvider.notifier).tutup();
      if (context.mounted) {
        await showDialog(
          context: context,
          builder: (d) => AlertDialog(
            title: const Text('Sesi ditutup'),
            content: _RingkasanSesiView(sesi: hasil),
            actions: [FilledButton(onPressed: () => Navigator.pop(d), child: const Text('OK'))],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) tampilPesan(context, pesanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.access_time),
                const SizedBox(width: 8),
                Expanded(child: Text('Sesi aktif', style: Theme.of(context).textTheme.titleMedium)),
                Text(sesi.kode, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
              ],
            ),
            const SizedBox(height: 4),
            Text('Mulai ${tanggalJam(sesi.mulai)}${sesi.namaShift == null ? '' : ' • ${sesi.namaShift}'}'),
            Text('Berjalan ${sesi.lamaBerjalan} (batas ${sesi.batasJam} jam, lalu ditutup otomatis)',
                style: TextStyle(color: sesi.peringatan ? const Color(0xFF8A5A00) : Theme.of(context).colorScheme.outline, fontSize: 12)),
            if (sesi.peringatan)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(sesi.pesanPeringatan, style: const TextStyle(color: Color(0xFF8A5A00), fontWeight: FontWeight.w600)),
              ),
            const Divider(height: 24),
            _RingkasanSesiView(sesi: sesi),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _tutup(context, ref),
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Tutup Sesi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingkasanSesiView extends StatelessWidget {
  final Sesi sesi;
  const _RingkasanSesiView({required this.sesi});

  @override
  Widget build(BuildContext context) {
    final r = sesi.ringkasan;
    Widget baris(String a, String b, {bool tebal = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(a)),
            Text(b, style: TextStyle(fontWeight: tebal ? FontWeight.bold : null)),
          ]),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        baris('Transaksi lunas (${r.lunas.jumlah})', rupiah(r.lunas.total), tebal: true),
        for (final m in r.perMetode) baris('  ${m.metode} (${m.jumlah})', rupiah(m.total)),
        baris('Tagihan terbuka (${r.simpan.jumlah})', rupiah(r.simpan.total)),
      ],
    );
  }
}
