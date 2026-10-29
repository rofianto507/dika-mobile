import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/api_exception.dart';
import '../../../shared/widgets/logo_dika.dart';
import '../../sesi/presentation/sesi_controller.dart';
import 'auth_controller.dart';

/// Tampil saat memeriksa login/sesi; jika gagal (mis. offline) tampilkan tombol coba lagi
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final sesi = ref.watch(sesiControllerProvider);
    final error = auth.error ?? sesi.error;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LogoDika(tinggi: 96),
              const SizedBox(height: 16),
              Text(AppConfig.appName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 32),
              if (error == null)
                const CircularProgressIndicator()
              else ...[
                Text(pesanError(error), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    if (auth.hasError) {
                      ref.invalidate(authControllerProvider);
                    } else {
                      ref.invalidate(sesiControllerProvider);
                    }
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
