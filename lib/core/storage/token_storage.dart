import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Menyimpan token login di penyimpanan terenkripsi perangkat.
/// Token juga disimpan di memori agar tidak membaca storage di setiap request.
class TokenStorage {
  static const _key = 'dika_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _cache;
  bool _loaded = false;

  Future<String?> read() async {
    if (!_loaded) {
      _cache = await _storage.read(key: _key);
      _loaded = true;
    }
    return _cache;
  }

  Future<void> save(String token) async {
    _cache = token;
    _loaded = true;
    await _storage.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: _key);
  }
}
