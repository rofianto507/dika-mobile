import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';

/// Foto produk dari server; jika kosong tampilkan inisial nama
class FotoProduk extends StatelessWidget {
  final String? foto;
  final String nama;
  final double? size;
  final BorderRadius radius;

  const FotoProduk({super.key, this.foto, required this.nama, this.size, this.radius = const BorderRadius.all(Radius.circular(8))});

  @override
  Widget build(BuildContext context) {
    final cadangan = _Inisial(nama: nama);
    final ada = foto != null && foto!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: ada
            ? CachedNetworkImage(
                imageUrl: AppConfig.fileBaseUrl + Uri.encodeFull(foto!),
                fit: BoxFit.cover,
                placeholder: (_, _) => cadangan,
                errorWidget: (_, _, _) => cadangan,
              )
            : cadangan,
      ),
    );
  }
}

class _Inisial extends StatelessWidget {
  final String nama;
  const _Inisial({required this.nama});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
    final inisial = kata.take(2).map((k) => k[0].toUpperCase()).join();
    return Container(
      color: scheme.primaryContainer,
      alignment: Alignment.center,
      child: Text(inisial, style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.bold, fontSize: 18)),
    );
  }
}
