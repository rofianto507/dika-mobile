import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Versi aplikasi dari pubspec (`version: 1.0.0+1` -> nama versi 1.0.0, build 1)
final infoAplikasiProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

String teksVersi(PackageInfo info) {
  final build = info.buildNumber.isEmpty ? '' : ' (build ${info.buildNumber})';
  return 'Versi ${info.version}$build${kDebugMode ? ' • debug' : ''}';
}

/// "Versi 1.0.0 (build 1)" kecil dan redup; tidak menampilkan apa pun selama dimuat atau jika gagal
class VersiApp extends ConsumerWidget {
  final TextAlign textAlign;
  const VersiApp({super.key, this.textAlign = TextAlign.center});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(infoAplikasiProvider).value;
    if (info == null) return const SizedBox.shrink();
    return Text(
      teksVersi(info),
      textAlign: textAlign,
      style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12),
    );
  }
}
