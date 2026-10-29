import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/api_exception.dart';
import '../../../shared/widgets/password_field.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/presentation/auth_controller.dart';
import 'buka_tautan.dart';

/// Hapus akun dari dalam aplikasi (syarat Google Play). Kasir: langsung dihapus. Pemilik usaha: permintaan dicatat.
class HapusAkunScreen extends ConsumerStatefulWidget {
  const HapusAkunScreen({super.key});

  @override
  ConsumerState<HapusAkunScreen> createState() => _HapusAkunScreenState();
}

class _HapusAkunScreenState extends ConsumerState<HapusAkunScreen> {
  final _password = TextEditingController();
  bool _mengerti = false;
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  bool get _siap => _mengerti && _password.text.isNotEmpty && !_proses;

  Future<void> _hapus() async {
    final ok = await konfirmasi(
      context,
      judul: 'Hapus akun?',
      pesan: 'Tindakan ini tidak dapat dibatalkan.',
      ya: 'Hapus Akun',
    );
    if (!ok || !mounted) return;
    setState(() => _proses = true);
    try {
      final dihapus = await ref.read(authControllerProvider.notifier).hapusAkun(_password.text);
      if (!mounted) return;
      if (!dihapus) {
        // pemilik usaha: hanya permintaan yang dicatat
        tampilPesan(context, 'Permintaan hapus akun diterima. Pengelola memprosesnya dalam maksimal 30 hari.');
        context.pop();
      }
      // kasir: akun dihapus, router otomatis kembali ke layar login
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Hapus Akun')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Yang terjadi saat akun dihapus', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const _Butir(ikon: Icons.person_off_outlined, teks: 'Username, nama, foto, dan password Anda dihapus. Semua login di perangkat lain dicabut.'),
              const _Butir(ikon: Icons.receipt_long_outlined, teks: 'Riwayat sesi dan transaksi tetap tersimpan sebagai catatan pembukuan usaha, tanpa identitas Anda.'),
              const _Butir(ikon: Icons.storefront_outlined, teks: 'Pemilik usaha: permintaan dicatat dan diproses pengelola dalam maksimal 30 hari. Akun tidak langsung terhapus.'),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => bukaTautan(context, AppConfig.urlKebijakanPrivasi),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Baca Kebijakan Privasi'),
              ),
              const SizedBox(height: 8),
              PasswordField(
                controller: _password,
                label: 'Password (konfirmasi)',
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _mengerti,
                onChanged: (v) => setState(() => _mengerti = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: const Text('Saya mengerti akun ini akan dihapus dan tidak dapat dipulihkan.'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                onPressed: _siap ? _hapus : null,
                child: _proses
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Hapus Akun Saya'),
              ),
              const SizedBox(height: 12),
              Text(
                'Tidak bisa masuk ke aplikasi? Ajukan lewat ${AppConfig.host.replaceFirst('https://', '')}/hapus-akun.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.outline, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Butir extends StatelessWidget {
  final IconData ikon;
  final String teks;
  const _Butir({required this.ikon, required this.teks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 10),
          Expanded(child: Text(teks)),
        ],
      ),
    );
  }
}
