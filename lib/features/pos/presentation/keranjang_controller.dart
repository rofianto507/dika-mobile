import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/master_models.dart';
import '../data/penjualan_models.dart';

class BarisKeranjang {
  final Produk produk;
  final num qty;
  const BarisKeranjang(this.produk, this.qty);

  num get subtotal => produk.harga * qty;
}

class Keranjang {
  /// Urutan sesuai produk ditambahkan
  final List<BarisKeranjang> baris;

  /// Terisi saat melanjutkan tagihan yang disimpan
  final int? idPenjualan;
  final String? kodePenjualan;
  final num dp;
  final String? metodeDp;
  final String? meja;
  final int cover;
  final Pelanggan pelanggan;
  final String catatan;
  final num diskon;

  const Keranjang({
    this.baris = const [],
    this.idPenjualan,
    this.kodePenjualan,
    this.dp = 0,
    this.metodeDp,
    this.meja,
    this.cover = 0,
    this.pelanggan = Pelanggan.anonim,
    this.catatan = '',
    this.diskon = 0,
  });

  bool get kosong => baris.isEmpty;
  num get jumlahItem => baris.fold(0, (a, b) => a + b.qty);
  num get subtotal => baris.fold(0, (a, b) => a + b.subtotal);

  num qtyProduk(int idProduk) {
    for (final b in baris) {
      if (b.produk.id == idProduk) return b.qty;
    }
    return 0;
  }

  Keranjang copyWith({
    List<BarisKeranjang>? baris,
    String? meja,
    int? cover,
    Pelanggan? pelanggan,
    String? catatan,
    num? diskon,
  }) {
    return Keranjang(
      baris: baris ?? this.baris,
      idPenjualan: idPenjualan,
      kodePenjualan: kodePenjualan,
      dp: dp,
      metodeDp: metodeDp,
      meja: meja ?? this.meja,
      cover: cover ?? this.cover,
      pelanggan: pelanggan ?? this.pelanggan,
      catatan: catatan ?? this.catatan,
      diskon: diskon ?? this.diskon,
    );
  }

  /// Body request ke API v2 (harga dihitung ulang di server)
  Map<String, dynamic> toBody() => {
        'items': [for (final b in baris) {'id_produk': b.produk.id, 'qty': b.qty}],
        'id_pelanggan': pelanggan.id,
        'meja': meja ?? '',
        'cover': cover,
        'catatan': catatan,
        'diskon': diskon,
      };
}

/// Perkiraan total di aplikasi; angka final selalu dari server
class Rincian {
  final num subtotal, diskon, pajak, service, total, dp, sisa;
  final num pajakPersen, servicePersen;
  const Rincian(this.subtotal, this.diskon, this.pajak, this.service, this.total, this.dp, this.sisa,
      {this.pajakPersen = 0, this.servicePersen = 0});
}

final keranjangProvider = NotifierProvider<KeranjangController, Keranjang>(KeranjangController.new);

final rincianProvider = Provider<Rincian>((ref) {
  final k = ref.watch(keranjangProvider);
  final profil = ref.watch(authControllerProvider).value;
  final sub = k.subtotal;
  final diskon = k.diskon.clamp(0, sub);
  final pajakPersen = profil?.pajakPersen ?? 0;
  final servicePersen = profil?.servicePersen ?? 0;
  // Sama dengan server: persen pajak/service dari subtotal setelah diskon, dibulatkan ke rupiah
  final dasar = sub - diskon;
  final pajak = (dasar * pajakPersen / 100).round();
  final service = (dasar * servicePersen / 100).round();
  final total = dasar + pajak + service;
  final sisa = (total - k.dp).clamp(0, double.infinity);
  return Rincian(sub, diskon, pajak, service, total, k.dp, sisa,
      pajakPersen: pajakPersen, servicePersen: servicePersen);
});

class KeranjangController extends Notifier<Keranjang> {
  @override
  Keranjang build() {
    // Kosongkan keranjang saat kasir berganti/logout
    ref.watch(authControllerProvider.select((s) => s.value?.idUser));
    return const Keranjang();
  }

  void tambah(Produk produk, [num qty = 1]) {
    final ada = state.qtyProduk(produk.id);
    ubahQty(produk, ada + qty);
  }

  void ubahQty(Produk produk, num qty) {
    final baris = [...state.baris];
    final i = baris.indexWhere((b) => b.produk.id == produk.id);
    if (qty <= 0) {
      if (i >= 0) baris.removeAt(i);
    } else if (i >= 0) {
      baris[i] = BarisKeranjang(baris[i].produk, qty);
    } else {
      baris.add(BarisKeranjang(produk, qty));
    }
    state = state.copyWith(baris: baris);
  }

  void hapus(int idProduk) {
    state = state.copyWith(baris: state.baris.where((b) => b.produk.id != idProduk).toList());
  }

  void aturMeja(String? meja, int cover) => state = state.copyWith(meja: meja ?? '', cover: cover);
  void aturPelanggan(Pelanggan p) => state = state.copyWith(pelanggan: p);
  void aturCatatan(String c) => state = state.copyWith(catatan: c);
  void aturDiskon(num d) => state = state.copyWith(diskon: d < 0 ? 0 : d);

  void kosongkan() => state = const Keranjang();

  /// Lanjutkan tagihan yang disimpan: isi keranjang dari data server
  void muatTagihan(Penjualan p) {
    state = Keranjang(
      baris: [
        for (final it in p.items)
          BarisKeranjang(
            Produk(id: it.idProduk, nama: it.nama, foto: it.foto, harga: it.harga, stok: 0, satuan: it.satuan),
            it.qty,
          ),
      ],
      idPenjualan: p.id,
      kodePenjualan: p.kode,
      dp: p.dp,
      metodeDp: p.metodeBayarDp,
      meja: p.meja,
      cover: p.cover,
      pelanggan: Pelanggan(p.idPelanggan, p.namaPelanggan ?? 'ANONIM'),
      catatan: p.catatan ?? '',
      diskon: p.diskon,
    );
  }
}
