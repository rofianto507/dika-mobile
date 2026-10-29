import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _angka = NumberFormat.decimalPattern('id_ID');

String rupiah(num nilai) => _rupiah.format(nilai);

/// Angka tanpa simbol, mis. untuk qty: 2 -> "2", 1.5 -> "1,5"
String angka(num nilai) => _angka.format(nilai);

DateTime? parseTanggal(String? s) => s == null ? null : DateTime.tryParse(s.replaceFirst(' ', 'T'));

String tanggalJam(String? s) {
  final t = parseTanggal(s);
  return t == null ? '-' : DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(t);
}

String jam(String? s) {
  final t = parseTanggal(s);
  return t == null ? '-' : DateFormat('HH:mm', 'id_ID').format(t);
}

String tanggalPanjang(DateTime t) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(t);

String tanggalApi(DateTime t) => DateFormat('yyyy-MM-dd').format(t);

final _persen = NumberFormat('#,##0.##', 'id_ID');

/// 10 -> "10%", 10.5 -> "10,5%"
String persenTeks(num p) => '${_persen.format(p)}%';

/// Persen pajak/service dari nominal yang tersimpan. Server menghitung
/// round(dasar * persen / 100), jadi dicari persen paling sederhana (bulat, lalu 1 dan
/// 2 desimal) yang menghasilkan nominal yang sama persis. Null bila tidak ada pungutan.
num? persenDari(num nilai, num dasar) {
  if (dasar <= 0 || nilai <= 0) return null;
  final kasar = nilai * 100 / dasar;
  for (final skala in const [1, 10, 100]) {
    final calon = (kasar * skala).round() / skala;
    if ((dasar * calon / 100).round() == nilai.round()) return calon;
  }
  return (kasar * 100).round() / 100;
}

/// "Pajak (10%)" atau "Pajak" bila persennya tidak diketahui
String labelPersen(String label, num? persen) => persen == null || persen <= 0 ? label : '$label (${persenTeks(persen)})';

num toNum(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

int toInt(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
