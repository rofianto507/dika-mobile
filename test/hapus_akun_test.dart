import 'package:dikamobile/features/akun/presentation/hapus_akun_screen.dart';
import 'package:dikamobile/features/auth/data/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository palsu: mencatat panggilan hapusAkun tanpa menyentuh jaringan
class _RepoPalsu implements AuthRepository {
  final List<String> dipanggil = [];

  @override
  Future<bool> punyaToken() async => false;

  @override
  Future<bool> hapusAkun(String password, {String? alasan}) async {
    dipanggil.add(password);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<_RepoPalsu> _buka(WidgetTester t) async {
  t.view.physicalSize = const Size(900, 1800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final r = _RepoPalsu();
  await t.pumpWidget(ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(r)],
    child: const MaterialApp(home: HapusAkunScreen()),
  ));
  await t.pumpAndSettle();
  return r;
}

Finder get _tombolHapus => find.widgetWithText(FilledButton, 'Hapus Akun Saya');

void main() {
  testWidgets('tombol hapus nonaktif sampai password diisi dan pernyataan dicentang', (t) async {
    await _buka(t);
    expect(t.widget<FilledButton>(_tombolHapus).onPressed, isNull);

    await t.enterText(find.byType(TextFormField), 'rahasia123');
    await t.pump();
    expect(t.widget<FilledButton>(_tombolHapus).onPressed, isNull, reason: 'belum dicentang');

    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    expect(t.widget<FilledButton>(_tombolHapus).onPressed, isNotNull);

    await t.enterText(find.byType(TextFormField), '');
    await t.pump();
    expect(t.widget<FilledButton>(_tombolHapus).onPressed, isNull, reason: 'password dikosongkan');
  });

  testWidgets('menjelaskan apa yang dihapus dan apa yang disimpan', (t) async {
    await _buka(t);
    expect(find.textContaining('Riwayat sesi dan transaksi tetap tersimpan'), findsOneWidget);
    expect(find.textContaining('Pemilik usaha'), findsOneWidget);
    expect(find.text('Baca Kebijakan Privasi'), findsOneWidget);
  });

  testWidgets('konfirmasi disetujui -> password dikirim ke server', (t) async {
    final r = await _buka(t);
    await t.enterText(find.byType(TextFormField), 'rahasia123');
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(_tombolHapus);
    await t.pumpAndSettle();
    expect(find.text('Hapus akun?'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Hapus Akun'))); // tombol di dialog konfirmasi
    await t.pumpAndSettle();
    expect(r.dipanggil, ['rahasia123']);
  });

  testWidgets('konfirmasi dibatalkan -> tidak ada permintaan ke server', (t) async {
    final r = await _buka(t);
    await t.enterText(find.byType(TextFormField), 'rahasia123');
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    await t.tap(_tombolHapus);
    await t.pumpAndSettle();
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(r.dipanggil, isEmpty);
  });
}
