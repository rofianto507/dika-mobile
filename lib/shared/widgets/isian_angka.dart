import 'package:flutter/widgets.dart';

/// Controller untuk isian angka yang dibuka dengan nilai lama (diskon, DP, jumlah item).
/// Nilai 0 dibiarkan kosong (tampilkan "0" lewat hintText), nilai lain langsung terpilih seluruhnya,
/// sehingga angka yang diketik menggantikan isi lama, bukan menempel di belakangnya (mis. "025000").
TextEditingController controllerAngka(num nilai, {String Function(num nilai)? format}) {
  final teks = nilai == 0 ? '' : (format ?? (n) => '${n.toInt()}')(nilai);
  return TextEditingController(text: teks)..selection = TextSelection(baseOffset: 0, extentOffset: teks.length);
}
