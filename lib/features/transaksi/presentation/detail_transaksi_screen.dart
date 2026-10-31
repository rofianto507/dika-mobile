import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/status_view.dart';
import '../../pos/data/penjualan_models.dart';
import '../../pos/presentation/keranjang_controller.dart';
import '../../printer/presentation/cetak_struk.dart';
import 'rincian_transaksi.dart';
import 'transaksi_providers.dart';

class DetailTransaksiScreen extends ConsumerStatefulWidget {
  final int id;
  const DetailTransaksiScreen({super.key, required this.id});

  @override
  ConsumerState<DetailTransaksiScreen> createState() => _DetailTransaksiScreenState();
}

class _DetailTransaksiScreenState extends ConsumerState<DetailTransaksiScreen> {
  bool _mencetak = false;

  Future<void> _cetak(Penjualan p) async {
    setState(() => _mencetak = true);
    try {
      await cetakTransaksi(context, ref, p, cetakUlang: true);
    } finally {
      if (mounted) setState(() => _mencetak = false);
    }
  }

  Future<void> _lanjutkan(Penjualan p) async {
    final k = ref.read(keranjangProvider);
    if (!k.kosong && k.idPenjualan != p.id) {
      final ok = await konfirmasi(
        context,
        judul: 'Ganti isi keranjang?',
        pesan: 'Keranjang saat ini belum disimpan dan akan diganti dengan tagihan ini.',
        ya: 'Ganti',
      );
      if (!ok) return;
    }
    ref.read(keranjangProvider.notifier).muatTagihan(p);
    if (mounted) context.go('/kasir');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(detailTransaksiProvider(widget.id));
    final p = data.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(p?.kode ?? 'Detail transaksi'),
        actions: [
          if (p != null)
            IconButton(
              tooltip: 'Pratinjau struk',
              icon: const Icon(Icons.visibility_outlined),
              onPressed: () => pratinjauStruk(context, ref, p, cetakUlang: true),
            ),
        ],
      ),
      body: data.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(detailTransaksiProvider(widget.id))),
        data: (p) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: Icon(p.lunas ? Icons.check_circle : Icons.schedule, size: 18),
                    label: Text(p.lunas ? 'Lunas' : 'Tagihan terbuka'),
                  ),
                ),
                const SizedBox(height: 8),
                RincianTransaksi(penjualan: p),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: p == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _mencetak ? null : () => _cetak(p),
                        icon: _mencetak
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.print_outlined),
                        label: Text(p.lunas ? 'Cetak Struk' : 'Cetak'),
                      ),
                    ),
                    if (!p.lunas) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.point_of_sale),
                          label: const Text('Lanjutkan Tagihan'),
                          onPressed: () => _lanjutkan(p),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
