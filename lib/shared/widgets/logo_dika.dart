import 'package:flutter/material.dart';

/// Logo DIKA (aset yang sama dengan logo di form login web)
class LogoDika extends StatelessWidget {
  final double tinggi;
  const LogoDika({super.key, this.tinggi = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/images/logo_dika.png', height: tinggi, filterQuality: FilterQuality.medium);
  }
}
