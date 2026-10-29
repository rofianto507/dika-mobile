import '../../../core/utils/format.dart';

class Kategori {
  final int id;
  final String nama;
  const Kategori(this.id, this.nama);

  factory Kategori.fromJson(Map<String, dynamic> j) => Kategori(toInt(j['id']), '${j['nama']}');
}

class Produk {
  final int id;
  final String? kode;
  final String nama;
  final String? foto;
  final num harga;
  final num stok;
  final String? satuan;
  final String? namaKategori;

  const Produk({
    required this.id,
    this.kode,
    required this.nama,
    this.foto,
    required this.harga,
    required this.stok,
    this.satuan,
    this.namaKategori,
  });

  factory Produk.fromJson(Map<String, dynamic> j) => Produk(
        id: toInt(j['id']),
        kode: j['kode'] as String?,
        nama: '${j['nama']}',
        foto: j['foto'] as String?,
        harga: toNum(j['harga_jual']),
        stok: toNum(j['stok']),
        satuan: j['nama_satuan'] as String?,
        namaKategori: j['nama_kategori'] as String?,
      );
}

class Meja {
  final int id;
  final String nama;
  const Meja(this.id, this.nama);

  factory Meja.fromJson(Map<String, dynamic> j) => Meja(toInt(j['id']), '${j['nama']}');
}

class Pelanggan {
  final int id;
  final String nama;
  final String? hp;
  const Pelanggan(this.id, this.nama, [this.hp]);

  /// Pelanggan default sistem (id 1, "ANONIM")
  static const anonim = Pelanggan(1, 'ANONIM');

  factory Pelanggan.fromJson(Map<String, dynamic> j) =>
      Pelanggan(toInt(j['id']), '${j['nama']}', j['hp'] as String?);
}

class MetodeBayar {
  final int id;
  final String nama;
  const MetodeBayar(this.id, this.nama);

  bool get tunai => nama.toUpperCase() == 'TUNAI';

  factory MetodeBayar.fromJson(Map<String, dynamic> j) => MetodeBayar(toInt(j['id']), '${j['nama']}');
}

class Halaman<T> {
  final List<T> items;
  final int page;
  final bool adaLagi;
  const Halaman(this.items, this.page, this.adaLagi);
}
