import 'dart:typed_data';

import 'package:dikamobile/features/auth/data/auth_models.dart';
import 'package:dikamobile/features/pos/data/penjualan_models.dart';
import 'package:dikamobile/features/printer/data/logo_struk.dart';
import 'package:dikamobile/features/printer/data/printer_settings.dart';
import 'package:dikamobile/features/printer/data/struk_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _profil = Profil(
  idUser: 1,
  username: 'kasir_uji',
  nama: 'Kasir Uji',
  idMitra: 46,
  namaMitra: 'MITRA UJI (TESTING)',
  idOutlet: 50,
  namaOutlet: 'Outlet Uji',
  alamatOutlet: 'Jl. Uji Coba No. 1, Jember',
  hpOutlet: '0812-3456-7890',
  pajakPersen: 10,
  servicePersen: 11,
);

Penjualan _transaksi({int status = 1}) => Penjualan(
      id: 7,
      kode: 'POS/46/50/000007',
      status: status,
      tanggal: '2026-10-26 04:45:10',
      namaPetugas: 'Kasir Uji',
      namaShift: 'Siang',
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
        ItemPenjualan(idProduk: 1, nama: 'Nasi Goreng Spesial Telur Mata Sapi Pedas', satuan: 'Porsi', harga: 18000, qty: 1, subtotal: 18000),
        ItemPenjualan(idProduk: 2, nama: 'Es Teh Manis', satuan: 'Gelas', harga: 4000, qty: 2, subtotal: 8000),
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
    expect(teks, contains('2 Gelas x 4.000'));
    expect(RegExp(r'TOTAL\s+Rp 30\.250').hasMatch(teks), isTrue);
    expect(RegExp(r'Pajak \(10%\)\s+2\.500').hasMatch(teks), isTrue);
    expect(RegExp(r'Service \(11%\)\s+2\.750').hasMatch(teks), isTrue);
    expect(RegExp(r'Kembali\s+19\.750').hasMatch(teks), isTrue);
    expect(teks, isNot(contains('TAGIHAN')));
    expect(teks, isNot(contains('Powered by')));
  });

  test('struk lunas: label LUNAS, HP outlet, shift, satuan, ringkasan, hemat, kaki DIKA dan waktu cetak', () {
    final baris = StrukBuilder(LebarKertas.mm58).bangun(IsiStruk(
      profil: _profil,
      penjualan: _transaksi(),
      footer: 'Terima kasih\nWiFi: KafeKu / 12345678',
      waktuCetak: DateTime(2026, 10, 31, 17, 45),
    ));
    final teks = baris.map((b) => b.teks).join('\n');
    expect(teks, contains('Telp/WA 0812-3456-7890'));
    expect(teks, contains('** LUNAS **'));
    expect(teks, isNot(contains('CETAK ULANG')));
    expect(teks, contains('Kasir    : Kasir Uji (Siang)'));
    expect(teks, contains('1 Porsi x 18.000'));
    expect(teks, contains('2 jenis, 3 barang'));
    expect(teks, contains('Anda hemat Rp 1.000'));
    final total = baris.firstWhere((b) => b.teks.startsWith('TOTAL'));
    expect(total.tebal && !total.besar, isTrue, reason: 'TOTAL tebal satu baris biasa, tidak ditarik tinggi/lebar');
    // urutan kaki: footer mitra, logo DIKA, nama DIKA, waktu cetak
    final iWifi = baris.indexWhere((b) => b.teks == 'WiFi: KafeKu / 12345678');
    final iLogo = baris.indexWhere((b) => b.logoDika);
    final iMerek = baris.indexWhere((b) => b.teks == StrukBuilder.merekDika);
    expect(iWifi < iLogo && iLogo < iMerek, isTrue);
    expect(baris.last.teks, 'Dicetak 31/10/26 17:45');
    expect(StrukBuilder.merekDika, 'DIKA - Digital Kasir');
  });

  test('cetak ulang ditandai hanya pada struk lunas', () {
    String teks(int status) => StrukBuilder(LebarKertas.mm58)
        .bangun(IsiStruk(profil: _profil, penjualan: _transaksi(status: status), footer: '', cetakUlang: true))
        .map((b) => b.teks)
        .join('\n');
    expect(teks(1), contains('- CETAK ULANG -'));
    expect(teks(2), isNot(contains('CETAK ULANG')));
  });

  test('tanpa diskon tidak ada baris hemat; tanpa HP outlet tidak ada baris Telp', () {
    final p = _transaksi();
    final tanpaDiskon = Penjualan(
      id: p.id, kode: p.kode, status: 1, idPelanggan: 1, cover: 0, subtotal: 26000, diskon: 0, pajak: 0, service: 0,
      total: 26000, dp: 0, sisa: 0, diterima: 26000, kembalian: 0, jumlahItem: 2, metodeBayar: 'TUNAI', items: p.items,
    );
    const tanpaHp = Profil(
      idUser: 1, username: 'k', nama: 'K', idMitra: 1, namaMitra: 'M', idOutlet: 1, namaOutlet: 'O',
      pajakPersen: 0, servicePersen: 0,
    );
    final teks = StrukBuilder(LebarKertas.mm58)
        .bangun(IsiStruk(profil: tanpaHp, penjualan: tanpaDiskon, footer: ''))
        .map((b) => b.teks)
        .join('\n');
    expect(teks, isNot(contains('hemat')));
    expect(teks, isNot(contains('Telp/WA')));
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
      // baris TOTAL tidak memakai ukuran huruf ganda (GS ! n), jadi tidak ada ukuran yang "ditarik"
      final iTotal = String.fromCharCodes(data).indexOf('TOTAL');
      final sebelumTotal = data.sublist(iTotal - 8, iTotal);
      for (var i = 0; i < sebelumTotal.length - 1; i++) {
        expect(sebelumTotal[i] == 0x1D && sebelumTotal[i + 1] == 0x21 && sebelumTotal[i + 2] != 0, isFalse);
      }
    });

    test('logo DIKA ${lebar.mm} mm dicetak sebagai gambar di kaki, sebelum tulisan DIKA - Digital Kasir', () async {
      final b = StrukBuilder(lebar);
      final w = lebarLogoDikaDots(lebar);
      final gambar = img.Image(width: w, height: 32, numChannels: 3);
      img.fill(gambar, color: img.ColorRgb8(0, 0, 0));
      final logoDika = LogoStruk.dariPng(Uint8List.fromList(img.encodePng(gambar)))!;
      final baris = b.bangun(IsiStruk(profil: _profil, penjualan: _transaksi(), footer: 'Terima kasih'));
      final tanpa = await b.bytes(baris);
      final dengan = await b.bytes(baris, logoDika: logoDika);
      int cari(List<int> d, List<int> pola) {
        for (var i = 0; i <= d.length - pola.length; i++) {
          var cocok = true;
          for (var j = 0; j < pola.length && cocok; j++) {
            cocok = d[i + j] == pola[j];
          }
          if (cocok) return i;
        }
        return -1;
      }

      const gsv0 = [0x1D, 0x76, 0x30];
      expect(cari(tanpa, gsv0), -1, reason: 'tanpa logo tidak ada perintah gambar');
      final iGambar = cari(dengan, gsv0);
      final iMerek = cari(dengan, StrukBuilder.merekDika.codeUnits);
      expect(iGambar, greaterThan(cari(dengan, 'Terima kasih'.codeUnits)));
      expect(iGambar, lessThan(iMerek));
      // jarak kertas (ESC J n) tepat sesudah data gambar logo DIKA dan sebelum tulisan merek
      final iJarak = cari(dengan, StrukBuilder.majuTitik(StrukBuilder.jarakBawahLogoDika));
      expect(iJarak, greaterThan(iGambar));
      expect(iJarak, lessThan(iMerek));
      // pratinjau memakai penanda yang diganti gambar di layar, bukan teks tercetak
      expect(b.pratinjau(baris), contains(StrukBuilder.penandaLogoPratinjau));
      expect(String.fromCharCodes(dengan), isNot(contains('LOGO_DIKA')));
    });
  }
}
