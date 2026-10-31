import 'package:dikamobile/core/utils/format.dart';
import 'package:dikamobile/features/printer/data/printer_settings.dart';
import 'package:dikamobile/shared/widgets/isian_angka.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('isian angka', () {
    test('nilai 0 dibiarkan kosong agar angka yang diketik tidak menempel di belakang 0', () {
      final c = controllerAngka(0);
      expect(c.text, '');
    });

    test('nilai lama terpilih seluruhnya sehingga ketikan baru menggantikannya', () {
      final c = controllerAngka(25000);
      expect(c.text, '25000');
      expect(c.selection, const TextSelection(baseOffset: 0, extentOffset: 5));
      final q = controllerAngka(1.5, format: angka);
      expect(q.selection.extentOffset, q.text.length);
    });

    testWidgets('pilihan seluruh teks tetap ada setelah isian mendapat fokus otomatis', (t) async {
      final c = controllerAngka(25000);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: TextField(controller: c, autofocus: true))));
      await t.pump();
      expect(c.selection, const TextSelection(baseOffset: 0, extentOffset: 5));
      // mengetik saat seluruh teks terpilih menggantikan isi lama
      t.testTextInput.updateEditingValue(const TextEditingValue(text: '7', selection: TextSelection.collapsed(offset: 1)));
      await t.pump();
      expect(c.text, '7');
    });
  });

  group('pengaturan printer', () {
    test('cetak otomatis aktif secara bawaan pada perangkat yang belum pernah mengatur', () async {
      SharedPreferences.setMockInitialValues({});
      final ref = ProviderContainer();
      addTearDown(ref.dispose);
      final s = await ref.read(pengaturanPrinterProvider.future);
      expect(s.autoCetak, isTrue);
      expect(const PengaturanPrinter().autoCetak, isTrue);
    });

    test('pilihan kasir yang mematikan cetak otomatis tetap dihormati', () async {
      SharedPreferences.setMockInitialValues({'printer_auto_cetak': false});
      final ref = ProviderContainer();
      addTearDown(ref.dispose);
      expect((await ref.read(pengaturanPrinterProvider.future)).autoCetak, isFalse);
    });
  });
}
