class AppConfig {
  AppConfig._();

  static const String appName = 'DIKA Kasir';

  /// Domain server DIKA. Bisa diganti saat build:
  /// `flutter run --dart-define=DIKA_HOST=https://dika.siivais.com`
  static const String host = String.fromEnvironment(
    'DIKA_HOST',
    defaultValue: 'https://dika.siivais.com',
  );

  static const String apiBaseUrl = '$host/api/v2/';

  /// Halaman publik (juga dicantumkan di Google Play)
  static const String urlKebijakanPrivasi = '$host/kebijakan-privasi';
  static const String urlHapusAkun = '$host/hapus-akun';
  static const String urlDukungan = '$host/dukungan';

  /// Foto produk/kategori disimpan relatif terhadap folder `app/` di server
  static const String fileBaseUrl = '$host/app/';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const int pageSize = 30;

  /// Dicetak di footer struk; tetap sama walau host diganti saat pengembangan
  static const String domainResmi = 'dika.siivais.com';
}
