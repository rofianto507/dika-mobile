import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/sesi_models.dart';
import '../data/sesi_repository.dart';

final sesiControllerProvider = AsyncNotifierProvider<SesiController, Sesi?>(SesiController.new);

/// Sesi terakhir yang ditutup (untuk pemberitahuan "ditutup otomatis" di layar buka sesi)
final sesiTerakhirProvider = FutureProvider.autoDispose<SesiTerakhir?>((ref) {
  return ref.watch(sesiRepositoryProvider).terakhir();
});

final daftarShiftProvider = FutureProvider.autoDispose<List<Shift>>((ref) {
  return ref.watch(sesiRepositoryProvider).daftarShift();
});

/// Sesi kasir yang sedang terbuka (null = belum buka sesi)
class SesiController extends AsyncNotifier<Sesi?> {
  SesiRepository get _repo => ref.read(sesiRepositoryProvider);

  @override
  Future<Sesi?> build() async {
    final profil = ref.watch(authControllerProvider.select((s) => s.value?.idUser));
    if (profil == null) return null;
    return _repo.aktif();
  }

  Future<void> buka(int? idShift) async {
    state = AsyncData(await _repo.buka(idShift));
  }

  /// Mengembalikan sesi yang ditutup beserta ringkasannya
  Future<Sesi> tutup({String? catatan}) async {
    final sesi = await _repo.tutup(catatan: catatan);
    // Bisa jadi masih ada sesi lama yang terbuka; muat ulang dari server
    state = AsyncData(await _repo.aktif());
    return sesi;
  }

  /// Muat ulang ringkasan setelah ada transaksi
  Future<void> segarkan() async {
    final sesi = await _repo.aktif();
    state = AsyncData(sesi);
  }
}
