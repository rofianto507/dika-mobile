/// Error yang pesannya sudah ramah dan boleh langsung ditampilkan ke kasir
/// (dipakai ApiException, PrinterException, dan sejenisnya).
abstract interface class PesanSiapTampil implements Exception {
  String get pesanTampil;
}

/// Kesalahan dari API v2 atau jaringan, pesannya sudah siap ditampilkan ke kasir.
class ApiException implements PesanSiapTampil {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String get pesanTampil => message;

  @override
  String toString() => message;
}

/// Ambil pesan yang ramah untuk ditampilkan dari error apa pun
String pesanError(Object error) {
  if (error is PesanSiapTampil) return error.pesanTampil;
  return 'Terjadi kesalahan. Silakan coba lagi.';
}
