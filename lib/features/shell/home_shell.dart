import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';

/// Navigasi utama: Kasir, Transaksi, Akun (bar bawah di HP, rail di tablet)
class HomeShell extends StatelessWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  static const _tujuan = [
    ('/kasir', Icons.point_of_sale_outlined, Icons.point_of_sale, 'Kasir'),
    ('/transaksi', Icons.receipt_long_outlined, Icons.receipt_long, 'Transaksi'),
    ('/akun', Icons.person_outline, Icons.person, 'Akun'),
  ];

  int _indeks(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final i = _tujuan.indexWhere((t) => loc.startsWith(t.$1));
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final indeks = _indeks(context);
    void pilih(int i) => context.go(_tujuan[i].$1);

    if (context.isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: indeks,
              onDestinationSelected: pilih,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final t in _tujuan)
                  NavigationRailDestination(icon: Icon(t.$2), selectedIcon: Icon(t.$3), label: Text(t.$4)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: indeks,
        onDestinationSelected: pilih,
        destinations: [
          for (final t in _tujuan) NavigationDestination(icon: Icon(t.$2), selectedIcon: Icon(t.$3), label: t.$4),
        ],
      ),
    );
  }
}
