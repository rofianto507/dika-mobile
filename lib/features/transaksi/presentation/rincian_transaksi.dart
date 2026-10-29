import 'package:flutter/material.dart';

import '../../../core/utils/format.dart';
import '../../pos/data/penjualan_models.dart';

/// Daftar item dan rincian pembayaran sebuah transaksi
class RincianTransaksi extends StatelessWidget {
  final Penjualan penjualan;
  const RincianTransaksi({super.key, required this.penjualan});

  @override
  Widget build(BuildContext context) {
    final p = penjualan;
    final scheme = Theme.of(context).colorScheme;

    Widget baris(String label, String nilai, {bool tebal = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(child: Text(label, style: TextStyle(color: tebal ? null : scheme.onSurfaceVariant))),
              Text(nilai, style: TextStyle(fontWeight: tebal ? FontWeight.bold : FontWeight.w500)),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            baris('Tanggal', tanggalJam(p.tanggal)),
            if (p.namaPetugas != null) baris('Kasir', p.namaPetugas!),
            baris('Pelanggan', p.namaPelanggan ?? '-'),
            if ((p.meja ?? '').isNotEmpty) baris('Meja', '${p.meja}${p.cover > 0 ? ' • ${p.cover} orang' : ''}'),
            if ((p.catatan ?? '').isNotEmpty) baris('Catatan', p.catatan!),
            const Divider(height: 24),
            for (final it in p.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${angka(it.qty)} × ${rupiah(it.harga)}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Text(rupiah(it.subtotal)),
                  ],
                ),
              ),
            const Divider(height: 24),
            baris('Subtotal', rupiah(p.subtotal)),
            if (p.diskon > 0) baris('Diskon', '- ${rupiah(p.diskon)}'),
            if (p.pajak > 0) baris(labelPersen('Pajak', p.pajakPersen), rupiah(p.pajak)),
            if (p.service > 0) baris(labelPersen('Service', p.servicePersen), rupiah(p.service)),
            baris('Total', rupiah(p.total), tebal: true),
            if (p.dp > 0) baris('DP (${p.metodeBayarDp ?? '-'})', rupiah(p.dp)),
            if (p.lunas) ...[
              baris('Dibayar (${p.metodeBayar ?? '-'})', rupiah(p.diterima)),
              if (p.kembalian > 0) baris('Kembalian', rupiah(p.kembalian)),
            ] else
              baris('Sisa tagihan', rupiah(p.sisa), tebal: true),
          ],
        ),
      ),
    );
  }
}
