import 'package:dikamobile/features/pos/data/master_models.dart';
import 'package:dikamobile/features/pos/presentation/keranjang_controller.dart';
import 'package:dikamobile/features/pos/presentation/keranjang_panel.dart';
import 'package:dikamobile/features/pos/presentation/pos_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('meja banyak: daftar bergulir, jumlah tamu dan Terapkan tetap terjangkau', (tester) async {
    tester.view.physicalSize = const Size(720, 1280); // layar kecil 360x640 dp
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final meja = [for (var i = 1; i <= 150; i++) Meja(i, 'M$i')];
    await tester.pumpWidget(ProviderScope(
      overrides: [mejaProvider.overrideWith((ref) async => meja)],
      child: const MaterialApp(home: Scaffold(body: KeranjangPanel())),
    ));

    await tester.tap(find.widgetWithText(ActionChip, 'Meja'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull, reason: 'tidak boleh ada overflow');
    expect(find.text('Jumlah tamu (cover)'), findsOneWidget);
    expect(find.text('Terapkan'), findsOneWidget);
    final layar = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(tester.getBottomLeft(find.text('Terapkan')).dy, lessThanOrEqualTo(layar.height), reason: 'tombol Terapkan harus di dalam layar');
    expect(tester.getBottomLeft(find.text('Jumlah tamu (cover)')).dy, lessThanOrEqualTo(layar.height));

    // isi jumlah tamu tanpa menggulir daftar meja, lalu pilih meja hasil pencarian
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'M149');
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'M149'));
    await tester.pump();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    final k = ProviderScope.containerOf(tester.element(find.byType(KeranjangPanel))).read(keranjangProvider);
    expect(k.meja, 'M149');
    expect(k.cover, 2);
  });
}
