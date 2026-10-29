import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/akun/presentation/akun_screen.dart';
import '../../features/akun/presentation/ganti_password_screen.dart';
import '../../features/akun/presentation/hapus_akun_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/pos/data/penjualan_models.dart';
import '../../features/pos/presentation/bayar_screen.dart';
import '../../features/pos/presentation/pos_screen.dart';
import '../../features/pos/presentation/selesai_screen.dart';
import '../../features/printer/presentation/pengaturan_printer_screen.dart';
import '../../features/sesi/presentation/buka_sesi_screen.dart';
import '../../features/sesi/presentation/sesi_controller.dart';
import '../../features/shell/home_shell.dart';
import '../../features/transaksi/presentation/detail_transaksi_screen.dart';
import '../../features/transaksi/presentation/transaksi_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Router dievaluasi ulang setiap status login/sesi berubah
  final refresh = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.listen(sesiControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  const layarAwal = ['/splash', '/login', '/buka-sesi'];

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      String? ke(String tujuan) => loc == tujuan ? null : tujuan;

      final auth = ref.read(authControllerProvider);
      if (auth.isLoading || auth.hasError) return ke('/splash');
      if (auth.value == null) return ke('/login');

      final sesi = ref.read(sesiControllerProvider);
      if (sesi.isLoading || sesi.hasError) return ke('/splash');
      if (sesi.value == null) return ke('/buka-sesi');

      return layarAwal.contains(loc) ? '/kasir' : null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/buka-sesi', builder: (_, _) => const BukaSesiScreen()),
      ShellRoute(
        builder: (_, _, child) => HomeShell(child: child),
        routes: [
          GoRoute(path: '/kasir', pageBuilder: (_, _) => const NoTransitionPage(child: PosScreen())),
          GoRoute(path: '/transaksi', pageBuilder: (_, _) => const NoTransitionPage(child: TransaksiScreen())),
          GoRoute(path: '/akun', pageBuilder: (_, _) => const NoTransitionPage(child: AkunScreen())),
        ],
      ),
      GoRoute(path: '/keranjang', builder: (_, _) => const KeranjangScreen()),
      GoRoute(path: '/bayar', builder: (_, _) => const BayarScreen()),
      GoRoute(
        path: '/selesai',
        redirect: (_, s) => s.extra is Penjualan ? null : '/kasir',
        builder: (_, s) => SelesaiScreen(penjualan: s.extra as Penjualan),
      ),
      GoRoute(
        path: '/transaksi/:id',
        builder: (_, s) => DetailTransaksiScreen(id: int.parse(s.pathParameters['id']!)),
      ),
      GoRoute(path: '/ganti-password', builder: (_, _) => const GantiPasswordScreen()),
      GoRoute(path: '/hapus-akun', builder: (_, _) => const HapusAkunScreen()),
      GoRoute(path: '/printer', builder: (_, _) => const PengaturanPrinterScreen()),
    ],
  );
});
