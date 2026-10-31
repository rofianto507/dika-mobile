import '../../../core/utils/format.dart';

class ItemPenjualan {
  final int idProduk;
  final String nama;
  final String? foto;
  final String? satuan;
  final num harga;
  final num qty;
  final num subtotal;

  const ItemPenjualan({
    required this.idProduk,
    required this.nama,
    this.foto,
    this.satuan,
    required this.harga,
    required this.qty,
    required this.subtotal,
  });

  factory ItemPenjualan.fromJson(Map<String, dynamic> j) => ItemPenjualan(
        idProduk: toInt(j['id_produk']),
        nama: '${j['nama_produk'] ?? j['catatan'] ?? '-'}',
        foto: j['foto_produk'] as String?,
        satuan: j['nama_satuan'] as String?,
        harga: toNum(j['harga']),
        qty: toNum(j['qty']),
        subtotal: toNum(j['subtotal']),
      );
}

/// Transaksi dari server. status: 1 = lunas, 2 = disimpan (tagihan terbuka)
class Penjualan {
  final int id;
  final String kode;
  final int status;
  final String? tanggal;
  final String? namaPetugas;
  final String? namaShift;
  final int idPelanggan;
  final String? namaPelanggan;
  final String? meja;
  final int cover;
  final String? catatan;
  final String? metodeBayar;
  final String? metodeBayarDp;
  final num subtotal;
  final num diskon;
  final num pajak;
  final num service;
  final num total;
  final num dp;
  final num sisa;
  final num diterima;
  final num kembalian;
  final int jumlahItem;
  final List<ItemPenjualan> items;

  const Penjualan({
    required this.id,
    required this.kode,
    required this.status,
    this.tanggal,
    this.namaPetugas,
    this.namaShift,
    required this.idPelanggan,
    this.namaPelanggan,
    this.meja,
    required this.cover,
    this.catatan,
    this.metodeBayar,
    this.metodeBayarDp,
    required this.subtotal,
    required this.diskon,
    required this.pajak,
    required this.service,
    required this.total,
    required this.dp,
    required this.sisa,
    required this.diterima,
    required this.kembalian,
    required this.jumlahItem,
    this.items = const [],
  });

  bool get lunas => status == 1;

  /// Pajak dan service dihitung dari subtotal setelah diskon
  num get dasarPungutan => subtotal - diskon;

  /// Persen tidak disimpan per transaksi; dihitung balik dari nominal dan dasar pungutan
  num? get pajakPersen => persenDari(pajak, dasarPungutan);
  num? get servicePersen => persenDari(service, dasarPungutan);

  factory Penjualan.fromJson(Map<String, dynamic> j) => Penjualan(
        id: toInt(j['id']),
        kode: '${j['kode']}',
        status: toInt(j['status']),
        tanggal: j['datecreated'] as String?,
        namaPetugas: j['nama_petugas'] as String?,
        namaShift: j['nama_shift'] as String?,
        idPelanggan: toInt(j['id_pelanggan']),
        namaPelanggan: j['nama_pelanggan'] as String?,
        meja: j['meja'] as String?,
        cover: toInt(j['cover']),
        catatan: j['catatan'] as String?,
        metodeBayar: j['metode_bayar'] as String?,
        metodeBayarDp: j['metode_bayar_dp'] as String?,
        subtotal: toNum(j['subtotal']),
        diskon: toNum(j['diskon']),
        pajak: toNum(j['pajak']),
        service: toNum(j['service']),
        total: toNum(j['total']),
        dp: toNum(j['dp']),
        sisa: toNum(j['sisa']),
        diterima: toNum(j['diterima']),
        kembalian: toNum(j['kembalian']),
        jumlahItem: toInt(j['jumlah_item']),
        items: ((j['items'] as List?) ?? [])
            .map((e) => ItemPenjualan.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
