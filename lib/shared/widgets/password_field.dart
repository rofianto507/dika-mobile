import 'package:flutter/material.dart';

/// Kolom password dengan ikon mata untuk menampilkan/menyembunyikan teks.
/// Dipakai bersama oleh layar login dan ganti password agar perilakunya seragam.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? helperText;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final bool showPrefixIcon;

  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.helperText,
    this.textInputAction,
    this.validator,
    this.onFieldSubmitted,
    this.showPrefixIcon = false,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _sembunyi = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _sembunyi,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        prefixIcon: widget.showPrefixIcon ? const Icon(Icons.lock_outline) : null,
        suffixIcon: IconButton(
          tooltip: _sembunyi ? 'Tampilkan password' : 'Sembunyikan password',
          icon: Icon(_sembunyi ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _sembunyi = !_sembunyi),
        ),
      ),
    );
  }
}
