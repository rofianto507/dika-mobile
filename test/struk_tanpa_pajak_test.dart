import 'package:dikamobile/features/auth/data/auth_models.dart';
import 'package:dikamobile/features/pos/data/penjualan_models.dart';
import 'package:dikamobile/features/printer/data/printer_settings.dart';
import 'package:dikamobile/features/printer/data/struk_builder.dart';
import 'package:flutter_test/flutter_test.dart';

const _profil = Profil(
  idUser: 1, username: 'k', nama: 'Kasir', idMitra: 1, namaMitra: 'Mitra', idOutlet: 1,
  namaOutlet: 'Outlet', pajakPersen: 0, servicePersen: 0,
);

Penjualan _jual({num pajak = 0, num service = 0}) => Penjualan(
      id: 1, kode: 'POS/1/1/000001', status: 1, idPelanggan: 1, cover: 0,
      subtotal: 20000, diskon: 0, pajak: pajak, service: service, total: 20000 + pajak + service,
      dp: 0, sisa: 0, diterima: 50000, kembalian: 30000 - pajak - service, jumlahItem: 1, metodeBayar: 'TUNAI',
      items: const [ItemPenjualan(idProduk: 1, nama: 'Nasi Goreng', harga: 20000, qty: 1, subtotal: 20000)],
    );

String _teks(LebarKertas l, Penjualan p) =>
    StrukBuilder(l).bangun(IsiStruk(profil: _profil, penjualan: p, footer: 'Terima kasih')).map((b) => b.teks).join('\n');

void main() {
  for (final l in LebarKertas.values) {
    test('${l.mm} mm: pajak & service 0 tidak dicetak sama sekali', () {
      final t = _teks(l, _jual());
      expect(t, isNot(contains('Pajak')));
      expect(t, isNot(contains('Service')));
      expect(RegExp(r'Subtotal\s+20\.000\nTOTAL\s+Rp 20\.000').hasMatch(t), isTrue, reason: 'Subtotal langsung diikuti TOTAL');
    });

    test('${l.mm} mm: hanya service yang dicetak bila pajak 0', () {
      final t = _teks(l, _jual(service: 1000));
      expect(t, isNot(contains('Pajak')));
      expect(RegExp(r'Service \(5%\)\s+1\.000').hasMatch(t), isTrue);
    });
  }
}
