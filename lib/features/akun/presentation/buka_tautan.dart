import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/widgets/status_view.dart';

/// Buka tautan web di browser. Bila gagal, tampilkan pesan yang memuat alamatnya.
Future<void> bukaTautan(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!ok && context.mounted) {
    tampilPesan(context, 'Tidak dapat membuka browser. Buka $url secara manual.', error: true);
  }
}
