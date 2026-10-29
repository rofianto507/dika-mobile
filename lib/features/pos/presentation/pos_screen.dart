import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../shared/widgets/foto_produk.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../sesi/presentation/banner_sesi.dart';
import '../../sesi/presentation/sesi_controller.dart';
import '../data/master_models.dart';
import 'keranjang_controller.dart';
import 'keranjang_panel.dart';
import 'pos_providers.dart';

/// Layar kasir: daftar produk + keranjang (berdampingan di tablet)
class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> with WidgetsBindingObserver {
  Timer? _pembaruan;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Muat ulang sesi tiap menit agar peringatan batas durasi (atau penutupan otomatis) cepat terlihat
    _pembaruan = Timer.periodic(const Duration(minutes: 1), (_) => _segarkan());
  }

  @override
  void dispose() {
    _pembaruan?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _segarkan();
  }

  void _segarkan() {
    ref.read(sesiControllerProvider.notifier).segarkan().catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final profil = ref.watch(authControllerProvider).value;
    final sesi = ref.watch(sesiControllerProvider).value;
    final tablet = context.isTablet;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(profil?.namaOutlet ?? 'Kasir'),
            if (sesi != null)
              Text('${sesi.kode}${sesi.namaShift == null ? '' : ' • ${sesi.namaShift}'}',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      body: Column(
        children: [
          if (sesi != null && sesi.peringatan)
            BannerPeringatanSesi(sesi: sesi, onTutup: () => context.go('/akun')),
          Expanded(
            child: tablet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Expanded(child: _AreaProduk()),
                      const VerticalDivider(width: 1),
                      SizedBox(width: 400, child: Material(color: Colors.white, child: const KeranjangPanel())),
                    ],
                  )
                : const _AreaProduk(),
          ),
        ],
      ),
      bottomNavigationBar: tablet ? null : const _BarKeranjang(),
    );
  }
}

class _AreaProduk extends ConsumerStatefulWidget {
  const _AreaProduk();

  @override
  ConsumerState<_AreaProduk> createState() => _AreaProdukState();
}

class _AreaProdukState extends ConsumerState<_AreaProduk> {
  final _cari = TextEditingController();
  Timer? _tunda;

  @override
  void dispose() {
    _tunda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  void _onCari(String teks) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 400), () => ref.read(filterProdukProvider.notifier).cari(teks));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(filterProdukProvider);
    final kategori = ref.watch(kategoriProvider);
    final produk = ref.watch(daftarProdukProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _cari,
            onChanged: _onCari,
            decoration: InputDecoration(
              hintText: 'Cari nama atau kode produk',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _cari.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _cari.clear();
                        _onCari('');
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _Chip(label: 'Semua', aktif: filter.idKategori == null, onTap: () => ref.read(filterProdukProvider.notifier).kategori(null)),
              for (final k in kategori.value ?? const <Kategori>[])
                _Chip(label: k.nama, aktif: filter.idKategori == k.id, onTap: () => ref.read(filterProdukProvider.notifier).kategori(k.id)),
            ],
          ),
        ),
        Expanded(
          child: produk.when(
            skipLoadingOnReload: false,
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(daftarProdukProvider)),
            data: (d) {
              if (d.items.isEmpty) {
                return const EmptyView(icon: Icons.inventory_2_outlined, pesan: 'Produk tidak ditemukan');
              }
              return RefreshIndicator(
                onRefresh: () => ref.refresh(daftarProdukProvider.future),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 400) ref.read(daftarProdukProvider.notifier).muatLagi();
                    return false;
                  },
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 180,
                      childAspectRatio: 0.74,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: d.items.length + (d.memuatLagi ? 1 : 0),
                    itemBuilder: (_, i) => i >= d.items.length ? const LoadingView() : _KartuProduk(produk: d.items[i]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.aktif, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: aktif, onSelected: (_) => onTap()),
      );
}

class _KartuProduk extends ConsumerWidget {
  final Produk produk;
  const _KartuProduk({required this.produk});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(keranjangProvider.select((k) => k.qtyProduk(produk.id)));
    final scheme = Theme.of(context).colorScheme;
    final stokHabis = produk.stok <= 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: qty > 0 ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.5), width: qty > 0 ? 2 : 1),
      ),
      child: InkWell(
        onTap: () => ref.read(keranjangProvider.notifier).tambah(produk),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FotoProduk(foto: produk.foto, nama: produk.nama, radius: BorderRadius.zero),
                  if (qty > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: scheme.primary,
                        child: Text(angka(qty), style: TextStyle(color: scheme.onPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(produk.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.2)),
                  const SizedBox(height: 4),
                  Text(rupiah(produk.harga), style: TextStyle(color: scheme.primary, fontWeight: FontWeight.bold)),
                  Text(
                    'Stok ${angka(produk.stok)}${produk.satuan == null ? '' : ' ${produk.satuan}'}',
                    style: TextStyle(fontSize: 11, color: stokHabis ? scheme.error : scheme.outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan keranjang di bawah layar (HP)
class _BarKeranjang extends ConsumerWidget {
  const _BarKeranjang();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(keranjangProvider);
    final r = ref.watch(rincianProvider);
    if (k.kosong) return const SizedBox.shrink();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: FilledButton(
          onPressed: () => context.push('/keranjang'),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart_outlined),
              const SizedBox(width: 8),
              Text('${angka(k.jumlahItem)} item'),
              const Spacer(),
              Text(rupiah(r.total), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keranjang layar penuh untuk HP
class KeranjangScreen extends StatelessWidget {
  const KeranjangScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: const KeranjangPanel(),
    );
  }
}
