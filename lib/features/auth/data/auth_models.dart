import '../../../core/utils/format.dart';

/// Profil kasir yang login beserta mitra dan outlet tempatnya bertugas
class Profil {
  final int idUser;
  final String username;
  final String nama;
  final String? foto;
  final int idMitra;
  final String namaMitra;
  final String? logoMitra;
  final int idOutlet;
  final String namaOutlet;
  final String? alamatOutlet;
  final String? hpOutlet;
  final num pajakPersen;
  final num servicePersen;

  const Profil({
    required this.idUser,
    required this.username,
    required this.nama,
    this.foto,
    required this.idMitra,
    required this.namaMitra,
    this.logoMitra,
    required this.idOutlet,
    required this.namaOutlet,
    this.alamatOutlet,
    this.hpOutlet,
    required this.pajakPersen,
    required this.servicePersen,
  });

  factory Profil.fromJson(Map<String, dynamic> j) {
    final user = j['user'] as Map<String, dynamic>;
    final mitra = j['mitra'] as Map<String, dynamic>;
    final outlet = j['outlet'] as Map<String, dynamic>;
    return Profil(
      idUser: toInt(user['id']),
      username: '${user['username']}',
      nama: (user['nama'] as String?) ?? '${user['username']}',
      foto: user['foto'] as String?,
      idMitra: toInt(mitra['id']),
      namaMitra: '${mitra['nama'] ?? ''}',
      logoMitra: mitra['logo'] as String?,
      idOutlet: toInt(outlet['id']),
      namaOutlet: '${outlet['nama'] ?? ''}',
      alamatOutlet: outlet['alamat'] as String?,
      hpOutlet: outlet['hp'] as String?,
      pajakPersen: toNum(outlet['pajak']),
      servicePersen: toNum(outlet['service']),
    );
  }
}
