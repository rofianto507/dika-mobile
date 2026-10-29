import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import 'auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider), ref.watch(tokenStorageProvider));
});

class AuthRepository {
  final ApiClient _api;
  final TokenStorage _tokens;

  AuthRepository(this._api, this._tokens);

  Future<bool> punyaToken() async => (await _tokens.read()) != null;

  Future<Profil> login(String username, String password) async {
    final data = await _api.post('auth/login', {
      'username': username,
      'password': password,
      'device': 'DIKA Kasir Android',
    });
    await _tokens.save(data['token'] as String);
    return Profil.fromJson(data as Map<String, dynamic>);
  }

  Future<Profil> profil() async {
    final data = await _api.get('me');
    return Profil.fromJson(data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _api.post('auth/logout');
    } finally {
      await _tokens.clear();
    }
  }

  Future<void> hapusTokenLokal() => _tokens.clear();

  /// Hapus akun dari aplikasi. Mengembalikan true bila akun langsung dihapus (kasir);
  /// false bila hanya permintaan yang dicatat (pemilik usaha, diproses pengelola).
  Future<bool> hapusAkun(String password, {String? alasan}) async {
    final data = await _api.post('akun/hapus', {'password': password, if (alasan != null && alasan.isNotEmpty) 'alasan': alasan});
    final dihapus = (data is Map && data['dihapus'] == true);
    if (dihapus) await _tokens.clear();
    return dihapus;
  }

  Future<void> gantiPassword(String lama, String baru) async {
    await _api.post('auth/password', {'password_lama': lama, 'password_baru': baru});
  }
}
