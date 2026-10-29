import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, Profil?>(AuthController.new);

/// State login: null = belum login, Profil = sudah login.
class AuthController extends AsyncNotifier<Profil?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<Profil?> build() async {
    // Token kedaluwarsa di tengah pemakaian -> kembali ke layar login
    ref.read(apiClientProvider).onUnauthorized = _sesiLoginHabis;
    if (!await _repo.punyaToken()) return null;
    try {
      return await _repo.profil();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _repo.hapusTokenLokal();
        return null;
      }
      rethrow;
    }
  }

  /// Error dilempar ke pemanggil agar pesannya tampil di form login
  Future<void> login(String username, String password) async {
    final profil = await _repo.login(username, password);
    state = AsyncData(profil);
  }

  Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (_) {
      // token lokal tetap dihapus walau server tidak terjangkau
    }
    state = const AsyncData(null);
  }

  /// Hapus akun. true = akun kasir sudah dihapus dan aplikasi kembali ke layar login.
  Future<bool> hapusAkun(String password, {String? alasan}) async {
    final dihapus = await _repo.hapusAkun(password, alasan: alasan);
    if (dihapus) state = const AsyncData(null);
    return dihapus;
  }

  void _sesiLoginHabis() {
    if (state.value == null) return;
    _repo.hapusTokenLokal();
    state = const AsyncData(null);
  }
}
