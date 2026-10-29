import 'package:dikamobile/features/sesi/data/sesi_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> json({int berjalan = 100, int sisa = 980, bool peringatan = false}) => {
        'id': 1,
        'kode': 'SESI/1/000001',
        'datestart': '2026-10-29 07:00:00',
        'berjalan_menit': berjalan,
        'batas_jam': 18,
        'sisa_menit': sisa,
        'peringatan': peringatan,
        'ringkasan': <String, dynamic>{},
      };

  test('lamaTeks menampilkan jam dan menit', () {
    expect(lamaTeks(0), '0 mnt');
    expect(lamaTeks(40), '40 mnt');
    expect(lamaTeks(60), '1 j 0 mnt');
    expect(lamaTeks(965), '16 j 5 mnt');
    expect(lamaTeks(-5), '0 mnt');
  });

  test('Sesi membaca info batas durasi dari server', () {
    final s = Sesi.fromJson(json(berjalan: 970, sisa: 110, peringatan: true));
    expect(s.peringatan, isTrue);
    expect(s.lamaBerjalan, '16 j 10 mnt');
    expect(s.sisaWaktu, '1 j 50 mnt');
    expect(s.pesanPeringatan, contains('Akan ditutup otomatis dalam 1 j 50 mnt'));
  });

  test('sesi di bawah batas peringatan tidak memberi peringatan', () {
    final s = Sesi.fromJson(json());
    expect(s.peringatan, isFalse);
  });

  test('sesi yang sudah melewati batas memakai pesan segera ditutup', () {
    final s = Sesi.fromJson(json(berjalan: 1100, sisa: 0, peringatan: true));
    expect(s.pesanPeringatan, contains('melewati batas 18 jam'));
  });

  test('respons lama tanpa info batas tetap terbaca (kompatibel)', () {
    final s = Sesi.fromJson({'id': 2, 'kode': 'X', 'datestart': '2026-10-29 07:00:00', 'ringkasan': <String, dynamic>{}});
    expect(s.peringatan, isFalse);
    expect(s.batasJam, 18);
  });

  test('SesiTerakhir menandai penutupan otomatis', () {
    final t = SesiTerakhir.fromJson({'kode': 'S1', 'datestart': 'a', 'dateend': 'b', 'ditutup_otomatis': true, 'batas_jam': 18});
    expect(t.ditutupOtomatis, isTrue);
    final u = SesiTerakhir.fromJson({'kode': 'S2', 'ditutup_otomatis': false});
    expect(u.ditutupOtomatis, isFalse);
  });
}
