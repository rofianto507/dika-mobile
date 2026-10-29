import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/master_models.dart';
import '../data/pos_repository.dart';

final kategoriProvider = FutureProvider<List<Kategori>>((ref) {
  return ref.watch(posRepositoryProvider).kategori();
});

final mejaProvider = FutureProvider<List<Meja>>((ref) {
  return ref.watch(posRepositoryProvider).meja();
});

final metodeBayarProvider = FutureProvider<List<MetodeBayar>>((ref) {
  return ref.watch(posRepositoryProvider).metodeBayar();
});

class FilterProduk {
  final int? idKategori;
  final String cari;
  const FilterProduk({this.idKategori, this.cari = ''});
}

final filterProdukProvider = NotifierProvider<FilterProdukController, FilterProduk>(FilterProdukController.new);

class FilterProdukController extends Notifier<FilterProduk> {
  @override
  FilterProduk build() => const FilterProduk();

  void kategori(int? id) => state = FilterProduk(idKategori: id, cari: state.cari);
  void cari(String teks) => state = FilterProduk(idKategori: state.idKategori, cari: teks.trim());
}

class DaftarProduk {
  final List<Produk> items;
  final int page;
  final bool adaLagi;
  final bool memuatLagi;
  const DaftarProduk(this.items, this.page, this.adaLagi, {this.memuatLagi = false});
}

final daftarProdukProvider = AsyncNotifierProvider<DaftarProdukController, DaftarProduk>(DaftarProdukController.new);

/// Produk per halaman sesuai filter; [muatLagi] dipanggil saat gulir mencapai bawah
class DaftarProdukController extends AsyncNotifier<DaftarProduk> {
  @override
  Future<DaftarProduk> build() async {
    final f = ref.watch(filterProdukProvider);
    final h = await ref.read(posRepositoryProvider).produk(idKategori: f.idKategori, cari: f.cari);
    return DaftarProduk(h.items, 1, h.adaLagi);
  }

  Future<void> muatLagi() async {
    final now = state.value;
    if (now == null || !now.adaLagi || now.memuatLagi) return;
    state = AsyncData(DaftarProduk(now.items, now.page, now.adaLagi, memuatLagi: true));
    final f = ref.read(filterProdukProvider);
    try {
      final h = await ref.read(posRepositoryProvider).produk(page: now.page + 1, idKategori: f.idKategori, cari: f.cari);
      state = AsyncData(DaftarProduk([...now.items, ...h.items], h.page, h.adaLagi));
    } catch (_) {
      state = AsyncData(DaftarProduk(now.items, now.page, now.adaLagi));
    }
  }
}
