import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../pos/data/penjualan_models.dart';
import '../data/logo_struk.dart';
import '../data/printer_service.dart';
import '../data/printer_settings.dart';
import '../data/struk_builder.dart';

const footerBawaan = 'Terima kasih atas kunjungan Anda';

/// Footer struk dari server (per mitra); jika gagal dimuat pakai teks bawaan
final footerStrukProvider = FutureProvider<String>((ref) async {
  try {
    final data = await ref.watch(apiClientProvider).get('struk');
    final footer = (data['footer'] as String?)?.trim();
    return (footer == null || footer.isEmpty) ? footerBawaan : footer;
  } catch (_) {
    return footerBawaan;
  }
});

/// Susun baris struk untuk sebuah transaksi sesuai pengaturan kertas saat ini.
/// [cetakUlang] = struk transaksi lunas yang dicetak lagi dari menu Transaksi.
Future<(StrukBuilder, List<BarisStruk>, LogoStruk?, LogoStruk?)> susunStruk(WidgetRef ref, Penjualan p,
    {bool cetakUlang = false}) async {
  final profil = ref.read(authControllerProvider).value;
  if (profil == null) throw const PrinterException('Silakan login terlebih dahulu.');
  final pengaturan = await ref.read(pengaturanPrinterProvider.future);
  final footer = await ref.read(footerStrukProvider.future);
  final logo = await ref.read(logoStrukProvider(pengaturan.lebar).future);
  final logoDika = await ref.read(logoDikaProvider(pengaturan.lebar).future);
  final builder = StrukBuilder(pengaturan.lebar);
  final isi = IsiStruk(profil: profil, penjualan: p, footer: footer, cetakUlang: cetakUlang && p.lunas);
  return (builder, builder.bangun(isi), logo, logoDika);
}

/// Cetak transaksi ke printer terpilih. Mengembalikan true bila berhasil.
/// Semua pesan (sukses/gagal/printer belum diatur) ditampilkan di sini.
Future<bool> cetakTransaksi(BuildContext context, WidgetRef ref, Penjualan p,
    {bool diam = false, bool cetakUlang = false}) async {
  final pengaturan = await ref.read(pengaturanPrinterProvider.future);
  if (!pengaturan.adaPrinter) {
    if (context.mounted) {
      final ke = await konfirmasi(
        context,
        judul: 'Printer belum dipilih',
        pesan: 'Pilih printer Bluetooth terlebih dahulu di pengaturan printer.',
        ya: 'Atur Printer',
      );
      if (ke && context.mounted) context.push('/printer');
    }
    return false;
  }
  try {
    final (builder, baris, logo, logoDika) = await susunStruk(ref, p, cetakUlang: cetakUlang);
    await ref.read(printerServiceProvider).cetak(pengaturan.mac!, await builder.bytes(baris, logo: logo, logoDika: logoDika));
    if (context.mounted && !diam) tampilPesan(context, 'Struk dicetak');
    return true;
  } catch (e) {
    if (context.mounted) {
      tampilPesan(context, pesanError(e), error: true);
    }
    return false;
  }
}

/// Tampilkan pratinjau struk di layar (berguna tanpa printer)
Future<void> pratinjauStruk(BuildContext context, WidgetRef ref, Penjualan p, {bool cetakUlang = false}) async {
  final (builder, baris, logo, _) = await susunStruk(ref, p, cetakUlang: cetakUlang);
  if (!context.mounted) return;
  await tampilPratinjau(context, builder, baris, logo: logo);
}

Future<void> tampilPratinjau(BuildContext context, StrukBuilder builder, List<BarisStruk> baris, {LogoStruk? logo}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('Pratinjau struk (${builder.lebar.mm} mm)', style: Theme.of(c).textTheme.titleMedium),
          const SizedBox(height: 12),
          Center(child: KertasStruk(teks: builder.pratinjau(baris), karakter: builder.lebar.karakter, logo: logo)),
        ],
      ),
    ),
  );
}

/// Tampilan kertas struk dengan font monospasi; lebar mengikuti jumlah karakter per baris
class KertasStruk extends StatelessWidget {
  final String teks;
  final int karakter;
  final LogoStruk? logo;
  const KertasStruk({super.key, required this.teks, required this.karakter, this.logo});

  @override
  Widget build(BuildContext context) {
    const fontSize = 12.5;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (logo != null) ...[
              // lebar logo di layar sebanding dengan porsinya terhadap area cetak (384/576 titik)
              Image.memory(
                logo!.png,
                width: logo!.bitmap.width / (karakter == 48 ? 576 : 384) * karakter * 7.6,
                filterQuality: FilterQuality.none,
              ),
              const SizedBox(height: 8),
            ],
            for (final (i, bagian) in teks.split(StrukBuilder.penandaLogoPratinjau).indexed) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  // proporsi sama dengan cetakan: lebar logo DIKA terhadap area cetak (384/576 titik)
                  child: Image.asset(
                    'assets/images/logo_dika.png',
                    width: karakter * 7.6 * (karakter == 48 ? lebarLogoDikaDots(LebarKertas.mm80) / 576 : lebarLogoDikaDots(LebarKertas.mm58) / 384),
                  ),
                ),
              Text(
                bagian.replaceAll(RegExp(r'^\n|\n$'), ''),
                softWrap: false,
                style: const TextStyle(fontFamily: 'monospace', fontSize: fontSize, height: 1.35, color: Colors.black87),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
