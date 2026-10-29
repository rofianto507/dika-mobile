import 'package:dikamobile/features/auth/data/auth_models.dart';
import 'package:dikamobile/features/auth/presentation/auth_controller.dart';
import 'package:dikamobile/features/pos/data/master_models.dart';
import 'package:dikamobile/features/pos/data/penjualan_models.dart';
import 'package:dikamobile/features/pos/presentation/keranjang_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kasir di outlet dengan pajak 10% dan service 11% (sama seperti data produksi)
class _AuthPalsu extends AuthController {
  @override
  Future<Profil?> build() async => const Profil(
        idUser: 1,
        username: 'kasir',
        nama: 'Kasir',
        idMitra: 1,
        namaMitra: 'Mitra',
        idOutlet: 1,
        namaOutlet: 'Outlet',
        pajakPersen: 10,
        servicePersen: 11,
      );
}

const _kopi = Produk(id: 1, nama: 'Kopi', harga: 3000, stok: 10);
const _roti = Produk(id: 2, nama: 'Roti', harga: 1500, stok: 5);

Future<ProviderContainer> _container() async {
  final c = ProviderContainer(overrides: [authControllerProvider.overrideWith(_AuthPalsu.new)]);
  addTearDown(c.dispose);
  await c.read(authControllerProvider.future);
  return c;
}

void main() {
  test('tambah produk yang sama menambah qty, qty 0 menghapus baris', () async {
    final c = await _container();
    final k = c.read(keranjangProvider.notifier);
    k.tambah(_kopi);
    k.tambah(_kopi);
    k.tambah(_roti);
    expect(c.read(keranjangProvider).baris.length, 2);
    expect(c.read(keranjangProvider).qtyProduk(1), 2);
    k.ubahQty(_roti, 0);
    expect(c.read(keranjangProvider).baris.map((b) => b.produk.id), [1]);
  });

  test('rincian mengikuti rumus server (contoh transaksi 2797)', () async {
    final c = await _container();
    c.read(keranjangProvider.notifier).ubahQty(_kopi, 2); // 6.000
    final r = c.read(rincianProvider);
    expect(r.subtotal, 6000);
    expect(r.pajak, 600);
    expect(r.service, 660);
    expect(r.total, 7260);
  });

  test('diskon tidak melebihi subtotal dan DP mengurangi sisa', () async {
    final c = await _container();
    c.read(keranjangProvider.notifier).muatTagihan(const Penjualan(
      id: 9,
      kode: 'POS/1/1/000009',
      status: 2,
      idPelanggan: 1,
      cover: 2,
      subtotal: 3000,
      diskon: 0,
      pajak: 300,
      service: 330,
      total: 3630,
      dp: 1000,
      sisa: 2630,
      diterima: 0,
      kembalian: 0,
      jumlahItem: 1,
      items: [ItemPenjualan(idProduk: 1, nama: 'Kopi', harga: 3000, qty: 1, subtotal: 3000)],
    ));
    expect(c.read(rincianProvider).sisa, 2630);
    c.read(keranjangProvider.notifier).aturDiskon(99999);
    final r = c.read(rincianProvider);
    expect(r.diskon, 3000);
    // diskon menghabiskan subtotal -> pajak & service (dihitung setelah diskon) ikut nol
    expect(r.pajak, 0);
    expect(r.service, 0);
    expect(r.total, 0);
    expect(r.sisa, 0);
    expect(c.read(keranjangProvider).toBody()['items'], [
      {'id_produk': 1, 'qty': 1},
    ]);
  });
}
