import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../shared/widgets/status_view.dart';
import '../data/master_models.dart';
import 'keranjang_controller.dart';
import 'pos_providers.dart';
import 'transaksi_aksi.dart';

class BayarScreen extends ConsumerStatefulWidget {
  const BayarScreen({super.key});

  @override
  ConsumerState<BayarScreen> createState() => _BayarScreenState();
}

class _BayarScreenState extends ConsumerState<BayarScreen> {
  final _diterima = TextEditingController();
  MetodeBayar? _metode;
  bool _proses = false;

  @override
  void dispose() {
    _diterima.dispose();
    super.dispose();
  }

  num get _nilaiDiterima => num.tryParse(_diterima.text) ?? 0;

  /// Pecahan uang yang wajar di atas sisa tagihan (uang pas + pembulatan ke atas)
  List<num> _saran(num sisa) {
    final hasil = <num>{sisa};
    for (final kelipatan in [5000, 10000, 20000, 50000, 100000]) {
      final n = (sisa / kelipatan).ceil() * kelipatan;
      if (n > sisa) hasil.add(n);
    }
    return hasil.take(5).toList();
  }

  Future<void> _bayar(num sisa) async {
    final m = _metode;
    if (m == null) return;
    final diterima = m.tunai ? _nilaiDiterima : sisa;
    if (diterima < sisa) {
      tampilPesan(context, 'Uang diterima kurang dari total', error: true);
      return;
    }
    setState(() => _proses = true);
    try {
      final hasil = await kirimTransaksi(ref, aksi: 'bayar', extra: {'metode_bayar': m.nama, 'diterima': diterima});
      if (mounted) context.go('/selesai', extra: hasil);
    } catch (e) {
      if (mounted) {
        setState(() => _proses = false);
        tampilPesan(context, pesanError(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(rincianProvider);
    final kosong = ref.watch(keranjangProvider.select((k) => k.kosong));
    final metode = ref.watch(metodeBayarProvider);
    final scheme = Theme.of(context).colorScheme;
    final sisa = r.sisa;
    final kembalian = _nilaiDiterima - sisa;

    if (kosong && !_proses) {
      return Scaffold(appBar: AppBar(), body: const EmptyView(icon: Icons.shopping_cart_outlined, pesan: 'Keranjang kosong'));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: scheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(r.dp > 0 ? 'Sisa tagihan' : 'Total tagihan', style: TextStyle(color: scheme.onPrimaryContainer)),
                      const SizedBox(height: 4),
                      Text(rupiah(sisa),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: scheme.onPrimaryContainer,
                              )),
                      if (r.dp > 0)
                        Text('Total ${rupiah(r.total)} • DP ${rupiah(r.dp)}', style: TextStyle(color: scheme.onPrimaryContainer)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Metode bayar', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              metode.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(metodeBayarProvider)),
                data: (list) {
                  _metode ??= list.where((m) => m.tunai).firstOrNull ?? list.firstOrNull;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in list)
                        ChoiceChip(
                          label: Text(m.nama),
                          selected: _metode?.id == m.id,
                          onSelected: (_) => setState(() => _metode = m),
                        ),
                    ],
                  );
                },
              ),
              if (_metode?.tunai == true) ...[
                const SizedBox(height: 20),
                TextField(
                  controller: _diterima,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(labelText: 'Uang diterima', prefixText: 'Rp '),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in _saran(sisa))
                      ActionChip(
                        label: Text(n == sisa ? 'Uang pas' : rupiah(n)),
                        onPressed: () => setState(() => _diterima.text = '${n.toInt()}'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Kembalian', style: TextStyle(fontSize: 16)),
                    const Spacer(),
                    Text(
                      _diterima.text.isEmpty ? '-' : rupiah(kembalian < 0 ? 0 : kembalian),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: kembalian < 0 && _diterima.text.isNotEmpty ? scheme.error : null,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _proses || _metode == null || (_metode!.tunai && _nilaiDiterima < sisa) ? null : () => _bayar(sisa),
            child: _proses
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Bayar ${rupiah(sisa)}'),
          ),
        ),
      ),
    );
  }
}
