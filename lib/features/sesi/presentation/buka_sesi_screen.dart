import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/presentation/auth_controller.dart';
import 'banner_sesi.dart';
import 'sesi_controller.dart';

/// Kasir wajib membuka sesi (memilih shift) sebelum bertransaksi
class BukaSesiScreen extends ConsumerStatefulWidget {
  const BukaSesiScreen({super.key});

  @override
  ConsumerState<BukaSesiScreen> createState() => _BukaSesiScreenState();
}

class _BukaSesiScreenState extends ConsumerState<BukaSesiScreen> {
  int? _idShift;
  bool _proses = false;

  Future<void> _buka() async {
    setState(() => _proses = true);
    try {
      await ref.read(sesiControllerProvider.notifier).buka(_idShift);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profil = ref.watch(authControllerProvider).value;
    final shift = ref.watch(daftarShiftProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buka Sesi Kasir'),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text((profil?.nama ?? '?').substring(0, 1).toUpperCase())),
                  title: Text(profil?.nama ?? '-'),
                  subtitle: Text('${profil?.namaOutlet ?? '-'} • ${profil?.namaMitra ?? ''}'),
                ),
              ),
              if (ref.watch(sesiTerakhirProvider).value case final terakhir? when terakhir.ditutupOtomatis) ...[
                const SizedBox(height: 8),
                KartuSesiDitutupOtomatis(sesi: terakhir),
              ],
              const SizedBox(height: 16),
              Text(tanggalPanjang(DateTime.now()), style: TextStyle(color: scheme.outline)),
              const SizedBox(height: 8),
              Text('Pilih shift', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              shift.when(
                loading: () => const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(daftarShiftProvider)),
                data: (list) {
                  if (list.isEmpty) {
                    return const Card(
                      child: ListTile(
                        leading: Icon(Icons.info_outline),
                        title: Text('Outlet belum memiliki shift'),
                        subtitle: Text('Sesi tetap bisa dibuka tanpa shift.'),
                      ),
                    );
                  }
                  return RadioGroup<int>(
                    groupValue: _idShift,
                    onChanged: (v) => setState(() => _idShift = v),
                    child: Card(
                      child: Column(
                        children: [
                          for (final s in list)
                            RadioListTile<int>(
                              value: s.id,
                              title: Text(s.nama),
                              subtitle: s.rentangJam.isEmpty ? null : Text(s.rentangJam),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _proses || (shift.value?.isNotEmpty == true && _idShift == null) ? null : _buka,
                icon: _proses
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.play_arrow_rounded),
                label: const Text('Buka Sesi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
