import 'package:dikamobile/core/utils/versi_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

PackageInfo _info(String versi, String build) =>
    PackageInfo(appName: 'DIKA Kasir', packageName: 'id.selstudio.dikamobile', version: versi, buildNumber: build);

void main() {
  test('format teks versi memuat nama versi dan nomor build', () {
    expect(teksVersi(_info('1.0.0', '1')), startsWith('Versi 1.0.0 (build 1)'));
    expect(teksVersi(_info('2.3.1', '27')), startsWith('Versi 2.3.1 (build 27)'));
    expect(teksVersi(_info('1.0.0', '')), isNot(contains('build')));
  });

  testWidgets('widget VersiApp menampilkan versi dari platform', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [infoAplikasiProvider.overrideWith((ref) async => _info('1.4.2', '9'))],
      child: const MaterialApp(home: Scaffold(body: Center(child: VersiApp()))),
    ));
    expect(find.textContaining('Versi'), findsNothing); // selama dimuat tidak menampilkan apa pun
    await t.pumpAndSettle();
    expect(find.textContaining('Versi 1.4.2 (build 9)'), findsOneWidget);
  });

  testWidgets('bila versi gagal dibaca, tidak ada teks dan tidak error', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [infoAplikasiProvider.overrideWith((ref) async => throw Exception('gagal'))],
      child: const MaterialApp(home: Scaffold(body: Center(child: VersiApp()))),
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('Versi'), findsNothing);
    expect(t.takeException(), isNull);
  });
}

