import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'sesi_models.dart';

final sesiRepositoryProvider = Provider<SesiRepository>((ref) {
  return SesiRepository(ref.watch(apiClientProvider));
});

class SesiRepository {
  final ApiClient _api;
  SesiRepository(this._api);

  Future<Sesi?> aktif() async {
    final data = await _api.get('sesi/aktif');
    return data == null ? null : Sesi.fromJson(data as Map<String, dynamic>);
  }

  Future<SesiTerakhir?> terakhir() async {
    final data = await _api.get('sesi/terakhir');
    return data == null ? null : SesiTerakhir.fromJson(data as Map<String, dynamic>);
  }

  Future<List<Shift>> daftarShift() async {
    final data = await _api.get('shift') as List;
    return data.map((e) => Shift.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Sesi> buka(int? idShift) async {
    final data = await _api.post('sesi/buka', {'id_shift': idShift});
    return Sesi.fromJson(data as Map<String, dynamic>);
  }

  Future<Sesi> tutup({String? catatan}) async {
    final data = await _api.post('sesi/tutup', {'catatan': catatan});
    return Sesi.fromJson(data as Map<String, dynamic>);
  }
}
