import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/format.dart';
import '../../../shared/widgets/status_view.dart';
import '../../pos/data/penjualan_models.dart';
import 'transaksi_providers.dart';

/// Tagihan yang disimpan dan riwayat transaksi lunas per tanggal
class TransaksiScreen extends StatelessWidget {
  const TransaksiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transaksi'),
          bottom: const TabBar(tabs: [Tab(text: 'Tagihan Terbuka'), Tab(text: 'Lunas')]),
        ),
        body: const TabBarView(children: [_DaftarTransaksi(status: 'simpan'), _DaftarTransaksi(status: 'lunas')]),
      ),
    );
  }
}

class _DaftarTransaksi extends ConsumerStatefulWidget {
  final String status;
  const _DaftarTransaksi({required this.status});

  @override
  ConsumerState<_DaftarTransaksi> createState() => _DaftarTransaksiState();
}

class _DaftarTransaksiState extends ConsumerState<_DaftarTransaksi> with AutomaticKeepAliveClientMixin {
  DateTime _tanggal = DateTime.now();
  String _cari = '';
  Timer? _tunda;

  bool get _lunas => widget.status == 'lunas';

  FilterTransaksi get _filter => (status: widget.status, tanggal: _lunas ? tanggalApi(_tanggal) : null, cari: _cari);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _tunda?.cancel();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2022),
      lastDate: DateTime.now(),
    );
    if (t != null) setState(() => _tanggal = t);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final data = ref.watch(daftarTransaksiProvider(_filter));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Cari kode, meja, pelanggan', prefixIcon: Icon(Icons.search)),
                  onChanged: (v) {
                    _tunda?.cancel();
                    _tunda = Timer(const Duration(milliseconds: 400), () => setState(() => _cari = v.trim()));
                  },
                ),
              ),
              if (_lunas) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _pilihTanggal,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(tanggalApi(_tanggal) == tanggalApi(DateTime.now()) ? 'Hari ini' : tanggalApi(_tanggal)),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: data.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(daftarTransaksiProvider(_filter))),
            data: (h) {
              // tagihan terbuka dijumlahkan sisanya (sama dengan angka di kartu), lunas dijumlahkan totalnya
              final total = h.items.fold<num>(0, (a, p) => a + (p.lunas ? p.total : p.sisa));
              return RefreshIndicator(
                onRefresh: () => ref.refresh(daftarTransaksiProvider(_filter).future),
                child: h.items.isEmpty
                    ? ListView(children: [
                        const SizedBox(height: 80),
                        EmptyView(
                          icon: Icons.receipt_long_outlined,
                          pesan: _lunas ? 'Belum ada transaksi lunas pada tanggal ini' : 'Tidak ada tagihan terbuka',
                        ),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        itemCount: h.items.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                              child: Text('${h.items.length}${h.adaLagi ? '+' : ''} transaksi • ${_lunas ? '' : 'sisa '}${rupiah(total)}',
                                  style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                            );
                          }
                          return _KartuTransaksi(p: h.items[i - 1]);
                        },
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KartuTransaksi extends StatelessWidget {
  final Penjualan p;
  const _KartuTransaksi({required this.p});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final info = [
      if ((p.meja ?? '').isNotEmpty) 'Meja ${p.meja}',
      if (p.namaPelanggan != null && p.namaPelanggan != 'ANONIM') p.namaPelanggan!,
      '${p.jumlahItem} item',
      p.lunas ? (p.metodeBayar ?? '') : (p.dp > 0 ? 'DP ${rupiah(p.dp)}' : 'Belum bayar'),
    ];
    return Card(
      child: ListTile(
        onTap: () => context.push('/transaksi/${p.id}'),
        title: Text(p.kode, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${jam(p.tanggal)} • ${info.where((s) => s.isNotEmpty).join(' • ')}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(rupiah(p.lunas ? p.total : p.sisa), style: const TextStyle(fontWeight: FontWeight.bold)),
            if (!p.lunas) Text('sisa', style: TextStyle(fontSize: 11, color: scheme.outline)),
          ],
        ),
      ),
    );
  }
}
