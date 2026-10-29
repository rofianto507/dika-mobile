import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  /// Warna logo DIKA (sama dengan logo di form login web)
  static const Color brandCyan = Color(0xFF14CFFF);
  static const Color brandAbu = Color(0xFFC1C1C1);

  static ThemeData light() {
    // fidelity: primaryContainer = cyan logo persis; primary otomatis lebih gelap
    // (#006781) agar teks putih di tombol tetap terbaca (kontras 6,4:1)
    final scheme = ColorScheme.fromSeed(seedColor: brandCyan, dynamicSchemeVariant: DynamicSchemeVariant.fidelity);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF4F8FA),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

/// Lebar minimal untuk tata letak tablet (produk dan keranjang berdampingan)
const double lebarTablet = 840;

extension LayoutContext on BuildContext {
  bool get isTablet => MediaQuery.sizeOf(this).width >= lebarTablet;
}
