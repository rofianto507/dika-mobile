import 'package:dikamobile/core/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rumus server: round(subtotal * persen / 100)
num server(num subtotal, num persen) => (subtotal * persen / 100).round();

void main() {
  test('persen dihitung balik persis dari nominal hasil pembulatan server', () {
    final kasus = <(num, num)>[
      (29500, 10), (29500, 11), // contoh transaksi POS/46/50/004597
      (6000, 10.5), (12345, 2.75), (999, 7), (150000, 12.5), (2500, 0.5), (73, 11),
    ];
    for (final (subtotal, persen) in kasus) {
      expect(persenDari(server(subtotal, persen), subtotal), persen, reason: 'subtotal $subtotal persen $persen');
    }
  });

  test('tanpa pungutan atau subtotal nol menghasilkan null', () {
    expect(persenDari(0, 29500), isNull);
    expect(persenDari(100, 0), isNull);
  });

  test('format label persen gaya Indonesia', () {
    expect(persenTeks(10), '10%');
    expect(persenTeks(10.5), '10,5%');
    expect(persenTeks(2.75), '2,75%');
    expect(labelPersen('Pajak', 10), 'Pajak (10%)');
    expect(labelPersen('Service', 0), 'Service');
    expect(labelPersen('Service', null), 'Service');
  });
}
