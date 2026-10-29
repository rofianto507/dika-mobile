import 'package:dikamobile/features/auth/data/auth_models.dart';
import 'package:dikamobile/features/pos/data/penjualan_models.dart';
import 'package:dikamobile/features/printer/data/printer_settings.dart';
import 'package:dikamobile/features/printer/data/struk_builder.dart';
import 'package:flutter_test/flutter_test.dart';

const _profil = Profil(
  idUser: 1,
  username: 'kasir_uji',
  nama: 'Kasir Uji',
  idMitra: 46,
  namaMitra: 'MITRA UJI (TESTING)',
  idOutlet: 50,
  namaOutlet: 'Outlet Uji',
  alamatOutlet: 'Jl. Uji Coba No. 1, Jember',
  pajakPersen: 10,
  servicePersen: 11,
);

Penjualan _transaksi({int status = 1}) => Penjualan(
      id: 7,
      kode: 'POS/46/50/000007',
      status: status,
      tanggal: '2026-10-26 04:45:10',
      namaPetugas: 'Kasir Uji',
      idPelanggan: 2,
      namaPelanggan: 'Budi Uji',
      meja: '03',
      cover: 2,
      metodeBayar: status == 1 ? 'TUNAI' : null,
      subtotal: 26000,
      diskon: 1000,
      pajak: 2500,
      service: 2750,
      total: 30250,
      dp: status == 1 ? 0 : 10000,
      metodeBayarDp: status == 1 ? null : 'TUNAI',
      sisa: 20250,
      diterima: status == 1 ? 50000 : 0,
      kembalian: status == 1 ? 19750 : 0,
      jumlahItem: 2,
      items: const [
        ItemPenjualan(idProduk: 1, nama: 'Nasi Goreng Spesial Telur Mata Sapi Pedas', harga: 18000, qty: 1, subtotal: 18000),
        ItemPenjualan(idProduk: 2, nama: 'Es Teh Manis', harga: 4000, qty: 2, subtotal: 8000),
      ],
    );

void main() {
  _pratinjauTest();
  _byteTest();
  for (final lebar in LebarKertas.values) {
    group('struk ${lebar.mm} mm', () {
      final builder = StrukBuilder(lebar);

      test('tidak ada baris yang melebihi ${lebar.karakter} karakter', () {
        for (final status in [1, 2]) {
          final baris = builder.bangun(IsiStruk(profil: _profil, penjualan: _transaksi(status: status), footer: 'Terima kasih atas kunjungan Anda\nSampai jumpa lagi'));
          for (final b in baris) {
            final maks = b.besar ? lebar.karakter ~/ 2 : lebar.karakter;
            expect(b.teks.length, lessThanOrEqualTo(maks), reason: 'baris "${b.teks}"');
          }
        }
      });

      test('kiriKanan selalu pas selebar kertas dan memotong teks kiri bila perlu', () {
        expect(builder.kiriKanan('TOTAL', '30.460').length, lebar.karakter);
        final panjang = builder.kiriKanan('Nama produk yang sangat panjang sekali sampai tidak muat', '18.000');
        expect(panjang.length, lebar.karakter);
        expect(panjang.endsWith('18.000'), isTrue);
      });
    });
  }

  test('isi struk lunas memuat total, bayar, kembalian dan nama item', () {
    final teks = StrukBuilder(LebarKertas.mm58)
        .bangun(IsiStruk(profil: _profil, penjualan: _transaksi(), footer: 'Terima kasih'))
        .map((b) => b.teks)
        .join('\n');
    expect(teks, contains('POS/46/50/000007'));
    expect(teks, contains('26/10/2026 04:45'));
    expect(teks, contains('Meja     : 03 (2 org)'));
    expect(teks, contains('Es Teh Manis'));
    expect(teks, contains('2 x 4.000'));
    expect(RegExp(r'TOTAL\s+30\.250').hasMatch(teks), isTrue);
    expect(RegExp(r'Pajak \(10%\)\s+2\.500').hasMatch(teks), isTrue);
    expect(RegExp(r'Service \(11%\)\s+2\.750').hasMatch(teks), isTrue);
    expect(RegExp(r'Kembali\s+19\.750').hasMatch(teks), isTrue);
    expect(teks, isNot(contains('TAGIHAN')));
    expect(teks.trimRight().endsWith('Powered by dika.siivais.com'), isTrue);
  });

  test('tagihan belum lunas diberi judul TAGIHAN dan menampilkan sisa', () {
    final teks = StrukBuilder(LebarKertas.mm80)
        .bangun(IsiStruk(profil: _profil, penjualan: _transaksi(status: 2), footer: 'Terima kasih'))
        .map((b) => b.teks)
        .join('\n');
    expect(teks, contains('** TAGIHAN **'));
    expect(RegExp(r'SISA TAGIHAN\s+20\.250').hasMatch(teks), isTrue);
    expect(teks, isNot(contains('Kembali')));
  });

  test('karakter non-ASCII diganti agar aman untuk printer thermal', () {
    expect(StrukBuilder.ascii('Kopi × 2 – “enak” • ok…'), 'Kopi x 2 - "enak" * ok...');
    expect(StrukBuilder.ascii('Café\nbaru'), 'Caf? baru');
  });

  test('bungkus memecah kata yang lebih panjang dari baris', () {
    final baris = StrukBuilder(LebarKertas.mm58).bungkus('A' * 70);
    expect(baris.every((l) => l.length <= 32), isTrue);
    expect(baris.join(), 'A' * 70);
  });
}

void _pratinjauTest() {
  test('pratinjau memusatkan judul besar dengan lebar dua kali', () {
    final b = StrukBuilder(LebarKertas.mm58);
    final baris = b.pratinjau(b.bangunTes('Printer X')).split('\n');
    final judul = baris.first;
    expect(judul.trim(), 'T E S   C E T A K');
    // hasil pemusatan: sisa kiri dan kanan berbeda paling banyak 1 karakter
    final kiri = judul.length - judul.trimLeft().length;
    final kanan = 32 - judul.trimRight().length;
    expect((kiri - kanan).abs(), lessThanOrEqualTo(1));
  });
}

void _byteTest() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final lebar in LebarKertas.values) {
    test('perintah ESC/POS ${lebar.mm} mm: reset di awal, teks ASCII, potong kertas di akhir', () async {
      final b = StrukBuilder(lebar);
      final data = await b.bytes(b.bangun(IsiStruk(profil: _profil, penjualan: _transaksi(), footer: 'Terima kasih')));
      expect(data.sublist(0, 2), [0x1B, 0x40]); // ESC @ (inisialisasi)
      expect(data.length, greaterThan(300));
      // teks struk ikut terkirim sebagai byte ASCII
      expect(String.fromCharCodes(data.where((c) => c >= 32 && c < 127)), contains('POS/46/50/000007'));
      expect(data.sublist(data.length - 3), [0x1D, 0x56, 0x30]); // GS V 48 (potong penuh)
    });
  }
}
