import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/format.dart';
import '../../printer/data/printer_settings.dart';
import '../../printer/presentation/cetak_struk.dart';
import '../../transaksi/presentation/rincian_transaksi.dart';
import '../data/penjualan_models.dart';

/// Ringkasan setelah pembayaran berhasil, dengan cetak struk (otomatis bila diaktifkan)
class SelesaiScreen extends ConsumerStatefulWidget {
  final Penjualan penjualan;
  const SelesaiScreen({super.key, required this.penjualan});

  @override
  ConsumerState<SelesaiScreen> createState() => _SelesaiScreenState();
}

class _SelesaiScreenState extends ConsumerState<SelesaiScreen> {
  bool _mencetak = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cetakOtomatis());
  }

  Future<void> _cetakOtomatis() async {
    final s = await ref.read(pengaturanPrinterProvider.future);
    if (!mounted || !s.autoCetak || !s.adaPrinter) return;
    await _cetak();
  }

  Future<void> _cetak() async {
    setState(() => _mencetak = true);
    try {
      await cetakTransaksi(context, ref, widget.penjualan);
    } finally {
      if (mounted) setState(() => _mencetak = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final penjualan = widget.penjualan;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/kasir');
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 12),
                  Icon(Icons.check_circle_rounded, size: 80, color: Colors.green.shade600),
                  const SizedBox(height: 8),
                  Text('Pembayaran berhasil', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  Text(penjualan.kode, textAlign: TextAlign.center, style: TextStyle(color: scheme.outline)),
                  const SizedBox(height: 16),
                  if (penjualan.metodeBayar == 'TUNAI')
                    Card(
                      color: scheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Text('Kembalian'),
                            Text(rupiah(penjualan.kembalian),
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  RincianTransaksi(penjualan: penjualan),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _mencetak ? null : () => pratinjauStruk(context, ref, penjualan),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Pratinjau'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _mencetak ? null : _cetak,
                        style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                        icon: _mencetak
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.print_outlined),
                        label: const Text('Cetak Struk'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.go('/kasir'),
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Transaksi Baru'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
