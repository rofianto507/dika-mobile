import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import 'master_models.dart';
import 'penjualan_models.dart';

final posRepositoryProvider = Provider<PosRepository>((ref) {
  return PosRepository(ref.watch(apiClientProvider));
});

class PosRepository {
  final ApiClient _api;
  PosRepository(this._api);

  Future<List<T>> _list<T>(String path, T Function(Map<String, dynamic>) map) async {
    final data = await _api.get(path) as List;
    return data.map((e) => map(e as Map<String, dynamic>)).toList();
  }

  Future<List<Kategori>> kategori() => _list('kategori', Kategori.fromJson);

  Future<List<Meja>> meja() => _list('meja', Meja.fromJson);

  Future<List<MetodeBayar>> metodeBayar() => _list('metode-bayar', MetodeBayar.fromJson);

  Future<Halaman<Produk>> produk({int page = 1, int? idKategori, String? cari}) async {
    final data = await _api.get('produk', query: {
      'page': page,
      'limit': AppConfig.pageSize,
      'id_kategori': idKategori,
      'cari': cari,
    });
    final items = (data['items'] as List).map((e) => Produk.fromJson(e as Map<String, dynamic>)).toList();
    return Halaman(items, page, items.length >= AppConfig.pageSize);
  }

  Future<List<Pelanggan>> pelanggan({String? cari}) async {
    final data = await _api.get('pelanggan', query: {'cari': cari, 'limit': 50});
    return (data['items'] as List).map((e) => Pelanggan.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Halaman<Penjualan>> daftarPenjualan({
    required String status,
    int page = 1,
    String? tanggal,
    String? cari,
  }) async {
    final data = await _api.get('penjualan', query: {
      'status': status,
      'page': page,
      'limit': AppConfig.pageSize,
      'tanggal': tanggal,
      'cari': cari,
    });
    final items = (data['items'] as List).map((e) => Penjualan.fromJson(e as Map<String, dynamic>)).toList();
    return Halaman(items, page, items.length >= AppConfig.pageSize);
  }

  Future<Penjualan> detailPenjualan(int id) async {
    final data = await _api.get('penjualan/$id');
    return Penjualan.fromJson(data as Map<String, dynamic>);
  }

  /// Simpan transaksi baru (idPenjualan null) atau ubah tagihan yang disimpan
  Future<Penjualan> simpanPenjualan(int? idPenjualan, Map<String, dynamic> body) async {
    final data = idPenjualan == null
        ? await _api.post('penjualan', body)
        : await _api.put('penjualan/$idPenjualan', body);
    return Penjualan.fromJson(data as Map<String, dynamic>);
  }
}
