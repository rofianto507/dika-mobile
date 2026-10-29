import 'package:flutter/material.dart';

import '../data/sesi_models.dart';

/// Peringatan saat sesi mendekati batas durasi (akan ditutup otomatis oleh server)
class BannerPeringatanSesi extends StatelessWidget {
  final Sesi sesi;
  final VoidCallback onTutup;
  const BannerPeringatanSesi({super.key, required this.sesi, required this.onTutup});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF3CD),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFF8A5A00)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(sesi.pesanPeringatan, style: const TextStyle(color: Color(0xFF5C3B00), fontSize: 13)),
              ),
              TextButton(onPressed: onTutup, child: const Text('Tutup sesi')),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pemberitahuan bahwa sesi sebelumnya ditutup otomatis karena lupa ditutup
class KartuSesiDitutupOtomatis extends StatelessWidget {
  final SesiTerakhir sesi;
  const KartuSesiDitutupOtomatis({super.key, required this.sesi});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF3CD),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: Color(0xFF8A5A00)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sesi ${sesi.kode} ditutup otomatis karena berjalan lebih dari ${sesi.batasJam} jam tanpa ditutup. '
                'Transaksi di dalamnya tetap tersimpan. Biasakan menutup sesi setiap selesai bertugas.',
                style: const TextStyle(color: Color(0xFF5C3B00), fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
