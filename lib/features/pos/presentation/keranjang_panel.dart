import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../shared/widgets/isian_angka.dart';
import '../../../shared/widgets/status_view.dart';
import '../data/master_models.dart';
import '../data/pos_repository.dart';
import 'keranjang_controller.dart';
import 'pos_providers.dart';
import 'transaksi_aksi.dart';

/// Isi keranjang, info meja/pelanggan, rincian total, serta tombol Simpan & Bayar
class KeranjangPanel extends ConsumerWidget {
  const KeranjangPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(keranjangProvider);
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (k.idPenjualan != null)
          Container(
            color: scheme.secondaryContainer,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Icon(Icons.receipt_long, size: 18, color: scheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(child: Text('Tagihan ${k.kodePenjualan}', style: TextStyle(color: scheme.onSecondaryContainer))),
                TextButton(
                  onPressed: () async {
                    if (await konfirmasi(context, judul: 'Tutup tagihan?', pesan: 'Perubahan yang belum disimpan akan hilang.')) {
                      ref.read(keranjangProvider.notifier).kosongkan();
                    }
                  },
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ActionChip(
                avatar: const Icon(Icons.table_restaurant_outlined, size: 18),
                label: Text((k.meja ?? '').isEmpty ? 'Meja' : 'Meja ${k.meja}${k.cover > 0 ? ' • ${k.cover} org' : ''}'),
                onPressed: () => _pilihMeja(context, ref),
              ),
              ActionChip(
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text(k.pelanggan.nama),
                onPressed: () => _pilihPelanggan(context, ref),
              ),
              ActionChip(
                avatar: Icon(k.catatan.isEmpty ? Icons.note_add_outlined : Icons.sticky_note_2, size: 18),
                label: Text(k.catatan.isEmpty ? 'Catatan' : 'Ada catatan'),
                onPressed: () => _isiCatatan(context, ref),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: k.kosong
              ? const EmptyView(icon: Icons.shopping_cart_outlined, pesan: 'Keranjang kosong.\nKetuk produk untuk menambahkan.')
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: k.baris.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 12, endIndent: 12),
                  itemBuilder: (_, i) => _BarisItem(baris: k.baris[i]),
                ),
        ),
        const _Rincian(),
      ],
    );
  }

  Future<void> _pilihMeja(BuildContext context, WidgetRef ref) async {
    final k = ref.read(keranjangProvider);
    final hasil = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true, // jangan menutupi status bar (jam/baterai)
      builder: (_) => _PilihMejaSheet(meja: k.meja ?? '', cover: k.cover),
    );
    if (hasil != null) ref.read(keranjangProvider.notifier).aturMeja(hasil.$1, hasil.$2);
  }

  Future<void> _pilihPelanggan(BuildContext context, WidgetRef ref) async {
    final p = await showModalBottomSheet<Pelanggan>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PilihPelangganSheet(),
    );
    if (p != null) ref.read(keranjangProvider.notifier).aturPelanggan(p);
  }

  Future<void> _isiCatatan(BuildContext context, WidgetRef ref) async {
    final c = TextEditingController(text: ref.read(keranjangProvider).catatan);
    final hasil = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Catatan transaksi'),
        content: TextField(controller: c, maxLines: 3, maxLength: 300, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (hasil != null) ref.read(keranjangProvider.notifier).aturCatatan(hasil);
  }
}

class _BarisItem extends ConsumerWidget {
  final BarisKeranjang baris;
  const _BarisItem({required this.baris});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(keranjangProvider.notifier);
    final p = baris.produk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${rupiah(p.harga)} × ${angka(baris.qty)} = ${rupiah(baris.subtotal)}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(baris.qty <= 1 ? Icons.delete_outline : Icons.remove_circle_outline),
            onPressed: () => ctrl.ubahQty(p, baris.qty - 1),
          ),
          InkWell(
            onTap: () => _ubahJumlah(context, ref),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(angka(baris.qty), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => ctrl.ubahQty(p, baris.qty + 1),
          ),
        ],
      ),
    );
  }

  Future<void> _ubahJumlah(BuildContext context, WidgetRef ref) async {
    final c = controllerAngka(baris.qty, format: angka);
    final hasil = await showDialog<num>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(baris.produk.nama),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Jumlah', hintText: '0'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, num.tryParse(c.text.replaceAll(',', '.'))), child: const Text('OK')),
        ],
      ),
    );
    if (hasil != null) ref.read(keranjangProvider.notifier).ubahQty(baris.produk, hasil);
  }
}

class _Rincian extends ConsumerWidget {
  const _Rincian();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(keranjangProvider);
    final r = ref.watch(rincianProvider);
    final scheme = Theme.of(context).colorScheme;

    Widget baris(String label, num nilai, {bool tebal = false, VoidCallback? onTap}) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Text(label, style: TextStyle(fontWeight: tebal ? FontWeight.bold : null)),
                if (onTap != null) Icon(Icons.edit, size: 14, color: scheme.outline),
                const Spacer(),
                Text(rupiah(nilai), style: TextStyle(fontWeight: tebal ? FontWeight.bold : null, fontSize: tebal ? 18 : null)),
              ],
            ),
          ),
        );

    return Material(
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              baris('Subtotal', r.subtotal),
              baris('Diskon ', -r.diskon, onTap: k.kosong ? null : () => _ubahDiskon(context, ref)),
              if (r.pajak > 0) baris(labelPersen('Pajak', r.pajakPersen), r.pajak),
              if (r.service > 0) baris(labelPersen('Service', r.servicePersen), r.service),
              const Divider(),
              baris('Total', r.total, tebal: true),
              if (r.dp > 0) ...[baris('DP', -r.dp), baris('Sisa tagihan', r.sisa, tebal: true)],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: k.kosong ? null : () => _simpan(context, ref),
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Simpan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: k.kosong ? null : () => context.push('/bayar'),
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Bayar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ubahDiskon(BuildContext context, WidgetRef ref) async {
    final c = controllerAngka(ref.read(keranjangProvider).diskon);
    final hasil = await showDialog<num>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Diskon (Rp)'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(prefixText: 'Rp ', hintText: '0'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, num.tryParse(c.text) ?? 0), child: const Text('OK')),
        ],
      ),
    );
    if (hasil != null) ref.read(keranjangProvider.notifier).aturDiskon(hasil);
  }

  Future<void> _simpan(BuildContext context, WidgetRef ref) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _SimpanSheet(),
    );
    if (ok == true && context.mounted) {
      tampilPesan(context, 'Tagihan disimpan');
      if (context.canPop()) context.pop();
    }
  }
}

/// Simpan tagihan (open bill), opsional dengan DP
class _SimpanSheet extends ConsumerStatefulWidget {
  const _SimpanSheet();

  @override
  ConsumerState<_SimpanSheet> createState() => _SimpanSheetState();
}

class _SimpanSheetState extends ConsumerState<_SimpanSheet> {
  late final TextEditingController _dp;
  String? _metode;
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    final k = ref.read(keranjangProvider);
    _dp = controllerAngka(k.dp);
    _metode = k.metodeDp;
  }

  @override
  void dispose() {
    _dp.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final dp = num.tryParse(_dp.text) ?? 0;
    if (dp > 0 && _metode == null) {
      tampilPesan(context, 'Pilih metode bayar DP', error: true);
      return;
    }
    setState(() => _proses = true);
    try {
      await kirimTransaksi(ref, aksi: 'simpan', extra: {'dp': dp, 'metode_bayar_dp': _metode});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _proses = false);
        tampilPesan(context, pesanError(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(rincianProvider);
    final metode = ref.watch(metodeBayarProvider);
    final dp = num.tryParse(_dp.text) ?? 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Simpan tagihan', style: Theme.of(context).textTheme.titleLarge),
          Text('Total ${rupiah(r.total)}. Tagihan bisa dilanjutkan dari menu Transaksi.'),
          const SizedBox(height: 16),
          TextField(
            controller: _dp,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Uang muka / DP (opsional)', prefixText: 'Rp ', hintText: '0'),
            onChanged: (_) => setState(() {}),
          ),
          if (dp > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final m in metode.value ?? const <MetodeBayar>[])
                  ChoiceChip(
                    label: Text(m.nama),
                    selected: _metode?.toUpperCase() == m.nama.toUpperCase(),
                    onSelected: (_) => setState(() => _metode = m.nama),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _proses ? null : _kirim,
            child: _proses
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Simpan Tagihan'),
          ),
        ],
      ),
    );
  }
}

class _PilihMejaSheet extends ConsumerStatefulWidget {
  final String meja;
  final int cover;
  const _PilihMejaSheet({required this.meja, required this.cover});

  @override
  ConsumerState<_PilihMejaSheet> createState() => _PilihMejaSheetState();
}

class _PilihMejaSheetState extends ConsumerState<_PilihMejaSheet> {
  late String _meja = widget.meja;
  late int _cover = widget.cover;
  String _cari = '';

  /// Daftar meja bisa panjang: hanya daftar yang bergulir, jumlah tamu dan tombol Terapkan selalu terlihat
  @override
  Widget build(BuildContext context) {
    final meja = ref.watch(mejaProvider);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Meja & jumlah tamu', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Flexible(
              child: meja.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(mejaProvider)),
                data: (list) {
                  if (list.isEmpty) return const Text('Outlet belum memiliki data meja.');
                  final kata = _cari.trim().toLowerCase();
                  final tampil = kata.isEmpty ? list : list.where((m) => m.nama.toLowerCase().contains(kata)).toList();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (list.length > 12) ...[
                        TextField(
                          decoration: const InputDecoration(hintText: 'Cari meja', prefixIcon: Icon(Icons.search), isDense: true),
                          onChanged: (v) => setState(() => _cari = v),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Flexible(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(label: const Text('Tanpa meja'), selected: _meja.isEmpty, onSelected: (_) => setState(() => _meja = '')),
                              for (final m in tampil)
                                ChoiceChip(label: Text(m.nama), selected: _meja == m.nama, onSelected: (_) => setState(() => _meja = m.nama)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Jumlah tamu (cover)', overflow: TextOverflow.ellipsis)),
                IconButton(onPressed: _cover > 0 ? () => setState(() => _cover--) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text('$_cover', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(onPressed: () => setState(() => _cover++), icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.pop(context, (_meja, _cover)), child: const Text('Terapkan')),
          ],
        ),
      ),
    );
  }
}

class _PilihPelangganSheet extends ConsumerStatefulWidget {
  const _PilihPelangganSheet();

  @override
  ConsumerState<_PilihPelangganSheet> createState() => _PilihPelangganSheetState();
}

class _PilihPelangganSheetState extends ConsumerState<_PilihPelangganSheet> {
  String _cari = '';
  late Future<List<Pelanggan>> _hasil = _muat();

  Future<List<Pelanggan>> _muat() => ref.read(posRepositoryProvider).pelanggan(cari: _cari);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pilih pelanggan', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(hintText: 'Cari nama / no. HP', prefixIcon: Icon(Icons.search)),
              onSubmitted: (v) => setState(() {
                _cari = v.trim();
                _hasil = _muat();
              }),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Pelanggan>>(
                future: _hasil,
                builder: (_, s) {
                  if (s.hasError) {
                    return ErrorView(
                      error: s.error!,
                      // badan setState berupa blok: bentuk panah mengembalikan Future dan ditolak Flutter
                      onRetry: () => setState(() {
                        _hasil = _muat();
                      }),
                    );
                  }
                  if (!s.hasData) return const LoadingView();
                  final list = s.data!;
                  if (list.isEmpty) return const EmptyView(icon: Icons.person_search, pesan: 'Pelanggan tidak ditemukan');
                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(list[i].nama),
                      subtitle: list[i].hp == null || list[i].hp!.isEmpty ? null : Text(list[i].hp!),
                      onTap: () => Navigator.pop(context, list[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
