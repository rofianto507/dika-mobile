import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../error/api_exception.dart';
import '../storage/token_storage.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(tokenStorageProvider));
});

/// Dipanggil saat server menjawab 401 (token kedaluwarsa/dicabut).
/// Diisi oleh AuthController agar aplikasi kembali ke layar login.
typedef OnUnauthorized = void Function();

/// Klien HTTP untuk API v2. Semua respons berbentuk
/// `{status: 1|0, message, data}`; method di sini mengembalikan `data`
/// atau melempar [ApiException] dengan pesan dari server.
class ApiClient {
  final TokenStorage _tokens;
  late final Dio _dio;
  OnUnauthorized? onUnauthorized;

  ApiClient(this._tokens) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        // status 4xx tetap dibaca body-nya untuk mengambil pesan error
        validateStatus: (s) => s != null && s < 500,
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokens.read();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _kirim(() => _dio.get(path, queryParameters: _bersihkan(query)));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _kirim(() => _dio.post(path, data: body ?? {}));

  Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _kirim(() => _dio.put(path, data: body));

  Map<String, dynamic>? _bersihkan(Map<String, dynamic>? q) {
    if (q == null) return null;
    return Map.of(q)..removeWhere((_, v) => v == null || v == '');
  }

  Future<dynamic> _kirim(Future<Response> Function() request) async {
    final Response res;
    try {
      res = await request();
    } on DioException catch (e) {
      throw ApiException(_pesanJaringan(e), statusCode: e.response?.statusCode);
    }
    final body = res.data;
    if (body is! Map) {
      throw ApiException('Respons server tidak dikenali', statusCode: res.statusCode);
    }
    if (res.statusCode == 401) {
      onUnauthorized?.call();
    }
    if (body['status'] != 1) {
      throw ApiException(
        (body['message'] as String?) ?? 'Permintaan gagal',
        statusCode: res.statusCode,
      );
    }
    return body['data'];
  }

  String _pesanJaringan(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Koneksi ke server terlalu lama. Periksa internet Anda.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa internet Anda.';
      case DioExceptionType.badResponse:
        return 'Server sedang bermasalah (${e.response?.statusCode}). Coba lagi nanti.';
      default:
        return 'Terjadi kesalahan jaringan.';
    }
  }
}
