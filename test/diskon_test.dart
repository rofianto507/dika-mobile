import 'package:dikamobile/features/auth/data/auth_models.dart';
import 'package:dikamobile/features/auth/presentation/auth_controller.dart';
import 'package:dikamobile/features/pos/data/master_models.dart';
import 'package:dikamobile/features/pos/data/penjualan_models.dart';
import 'package:dikamobile/features/pos/presentation/keranjang_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Outlet pajak 10% dan service 11%
class _Auth extends AuthController {
  @override
  Future<Profil?> build() async => const Profil(
        idUser: 1, username: 'k', nama: 'K', idMitra: 1, namaMitra: 'M', idOutlet: 1, namaOutlet: 'O',
        pajakPersen: 10, servicePersen: 11,
      );
}

Penjualan _lama({required num subtotal, required num diskon, required num pajak, required num service}) => Penjualan(
      id: 1, kode: 'K', status: 1, idPelanggan: 1, cover: 0, subtotal: subtotal, diskon: diskon, pajak: pajak,
      service: service, total: subtotal - diskon + pajak + service, dp: 0, sisa: 0, diterima: 0, kembalian: 0, jumlahItem: 1,
    );

void main() {
  test('keranjang: pajak dan service dihitung dari subtotal setelah diskon', () async {
    final c = ProviderContainer(overrides: [authControllerProvider.overrideWith(_Auth.new)]);
    addTearDown(c.dispose);
    await c.read(authControllerProvider.future);
    c.read(keranjangProvider.notifier).ubahQty(const Produk(id: 1, nama: 'X', harga: 28000, stok: 9), 1);
    c.read(keranjangProvider.notifier).aturDiskon(5000);
    final r = c.read(rincianProvider);
    // transaksi produksi 2826 pada outlet 10%/11%: dasar 23.000
    expect(r.pajak, 2300);
    expect(r.service, 2530);
    expect(r.total, 28000 - 5000 + 2300 + 2530);
  });

  test('persen balik transaksi lama dihitung dari subtotal setelah diskon', () {
    // data produksi nyata (aplikasi lama): 2826 pada 10%/11%, 1297 pada 11%/10%
    final a = _lama(subtotal: 28000, diskon: 5000, pajak: 2300, service: 2530);
    expect(a.pajakPersen, 10);
    expect(a.servicePersen, 11);
    final b = _lama(subtotal: 60000, diskon: 9999, pajak: 5500, service: 5000);
    expect(b.pajakPersen, 11);
    expect(b.servicePersen, 10);
  });

  test('diskon sama dengan subtotal: tidak ada pungutan dan total nol', () async {
    final c = ProviderContainer(overrides: [authControllerProvider.overrideWith(_Auth.new)]);
    addTearDown(c.dispose);
    await c.read(authControllerProvider.future);
    c.read(keranjangProvider.notifier).ubahQty(const Produk(id: 1, nama: 'X', harga: 1000, stok: 9), 1);
    c.read(keranjangProvider.notifier).aturDiskon(5000); // melebihi subtotal -> dipotong
    final r = c.read(rincianProvider);
    expect(r.diskon, 1000);
    expect(r.pajak, 0);
    expect(r.service, 0);
    expect(r.total, 0);
  });
}
