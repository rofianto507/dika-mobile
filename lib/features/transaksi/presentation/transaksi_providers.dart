import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pos/data/master_models.dart';
import '../../pos/data/penjualan_models.dart';
import '../../pos/data/pos_repository.dart';

/// Filter daftar transaksi: status 'simpan' (tagihan terbuka) atau 'lunas'
typedef FilterTransaksi = ({String status, String? tanggal, String cari});

final daftarTransaksiProvider = FutureProvider.autoDispose.family<Halaman<Penjualan>, FilterTransaksi>((ref, f) {
  return ref.watch(posRepositoryProvider).daftarPenjualan(
        status: f.status,
        tanggal: f.tanggal,
        cari: f.cari.isEmpty ? null : f.cari,
      );
});

final detailTransaksiProvider = FutureProvider.autoDispose.family<Penjualan, int>((ref, id) {
  return ref.watch(posRepositoryProvider).detailPenjualan(id);
});
