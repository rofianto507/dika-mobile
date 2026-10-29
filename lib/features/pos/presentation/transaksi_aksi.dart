import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sesi/presentation/sesi_controller.dart';
import '../../transaksi/presentation/transaksi_providers.dart';
import '../data/penjualan_models.dart';
import '../data/pos_repository.dart';
import 'keranjang_controller.dart';
import 'pos_providers.dart';

/// Kirim isi keranjang ke server sebagai tagihan disimpan (`simpan`) atau lunas (`bayar`).
/// Setelah berhasil keranjang dikosongkan dan data terkait dimuat ulang.
Future<Penjualan> kirimTransaksi(WidgetRef ref, {required String aksi, Map<String, dynamic> extra = const {}}) async {
  final keranjang = ref.read(keranjangProvider);
  final hasil = await ref.read(posRepositoryProvider).simpanPenjualan(
    keranjang.idPenjualan,
    {...keranjang.toBody(), 'aksi': aksi, ...extra},
  );
  ref.read(keranjangProvider.notifier).kosongkan();
  ref.invalidate(daftarProdukProvider); // stok berubah
  ref.invalidate(daftarTransaksiProvider);
  ref.read(sesiControllerProvider.notifier).segarkan().ignore();
  return hasil;
}
