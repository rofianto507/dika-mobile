import '../../../core/utils/format.dart';

class Shift {
  final int id;
  final String nama;
  final String? keterangan;
  final String? jamMulai;
  final String? jamSelesai;

  const Shift({required this.id, required this.nama, this.keterangan, this.jamMulai, this.jamSelesai});

  factory Shift.fromJson(Map<String, dynamic> j) => Shift(
        id: toInt(j['id']),
        nama: '${j['nama']}',
        keterangan: j['keterangan'] as String?,
        jamMulai: j['jam_mulai'] as String?,
        jamSelesai: j['jam_selesai'] as String?,
      );

  String get rentangJam {
    if (jamMulai == null || jamSelesai == null) return '';
    return '${jamMulai!.substring(0, 5)} - ${jamSelesai!.substring(0, 5)}';
  }
}

class RingkasanBagian {
  final int jumlah;
  final num total;
  const RingkasanBagian(this.jumlah, this.total);

  factory RingkasanBagian.fromJson(Map<String, dynamic>? j) =>
      RingkasanBagian(toInt(j?['jumlah']), toNum(j?['total']));
}

class RingkasanMetode {
  final String metode;
  final int jumlah;
  final num total;
  const RingkasanMetode(this.metode, this.jumlah, this.total);
}

class RingkasanSesi {
  final RingkasanBagian lunas;
  final RingkasanBagian simpan;
  final List<RingkasanMetode> perMetode;

  const RingkasanSesi({required this.lunas, required this.simpan, required this.perMetode});

  factory RingkasanSesi.fromJson(Map<String, dynamic>? j) => RingkasanSesi(
        lunas: RingkasanBagian.fromJson(j?['lunas'] as Map<String, dynamic>?),
        simpan: RingkasanBagian.fromJson(j?['simpan'] as Map<String, dynamic>?),
        perMetode: ((j?['per_metode'] as List?) ?? [])
            .map((m) => RingkasanMetode('${m['metode_bayar'] ?? '-'}', toInt(m['jumlah']), toNum(m['total'])))
            .toList(),
      );
}

class Sesi {
  final int id;
  final String kode;
  final String? namaShift;
  final String? mulai;
  final RingkasanSesi ringkasan;

  /// Lama sesi berjalan (menit) dan batas durasi sebelum ditutup otomatis oleh server
  final int berjalanMenit;
  final int batasJam;
  final int sisaMenit;

  /// True saat sesi mendekati batas durasi: kasir diminta menutup sesi sebelum ditutup otomatis
  final bool peringatan;

  const Sesi({
    required this.id,
    required this.kode,
    this.namaShift,
    this.mulai,
    required this.ringkasan,
    this.berjalanMenit = 0,
    this.batasJam = 18,
    this.sisaMenit = 0,
    this.peringatan = false,
  });

  factory Sesi.fromJson(Map<String, dynamic> j) => Sesi(
        id: toInt(j['id']),
        kode: '${j['kode']}',
        namaShift: j['nama_shift'] as String?,
        mulai: j['datestart'] as String?,
        ringkasan: RingkasanSesi.fromJson(j['ringkasan'] as Map<String, dynamic>?),
        berjalanMenit: toInt(j['berjalan_menit']),
        batasJam: j['batas_jam'] == null ? 18 : toInt(j['batas_jam']),
        sisaMenit: toInt(j['sisa_menit']),
        peringatan: j['peringatan'] == true || j['peringatan'] == 1,
      );

  String get lamaBerjalan => lamaTeks(berjalanMenit);
  String get sisaWaktu => lamaTeks(sisaMenit);

  /// Pesan peringatan batas durasi untuk kasir
  String get pesanPeringatan => sisaMenit > 0
      ? 'Sesi sudah berjalan $lamaBerjalan. Akan ditutup otomatis dalam $sisaWaktu. Tutup sesi sekarang agar laporan tepat.'
      : 'Sesi melewati batas $batasJam jam dan segera ditutup otomatis. Tutup sesi sekarang.';
}

/// "5 j 20 mnt" / "40 mnt"
String lamaTeks(int menit) {
  final m = menit < 0 ? 0 : menit;
  final j = m ~/ 60;
  final sisa = m % 60;
  return j == 0 ? '$sisa mnt' : '$j j $sisa mnt';
}

/// Sesi terakhir kasir yang sudah ditutup; dipakai untuk memberi tahu bila ditutup otomatis oleh server
class SesiTerakhir {
  final String kode;
  final String? mulai;
  final String? selesai;
  final bool ditutupOtomatis;
  final int batasJam;

  const SesiTerakhir({required this.kode, this.mulai, this.selesai, required this.ditutupOtomatis, required this.batasJam});

  factory SesiTerakhir.fromJson(Map<String, dynamic> j) => SesiTerakhir(
        kode: '${j['kode']}',
        mulai: j['datestart'] as String?,
        selesai: j['dateend'] as String?,
        ditutupOtomatis: j['ditutup_otomatis'] == true || j['ditutup_otomatis'] == 1,
        batasJam: j['batas_jam'] == null ? 18 : toInt(j['batas_jam']),
      );
}
