import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/api_exception.dart';
import '../../../shared/widgets/password_field.dart';
import '../../../shared/widgets/status_view.dart';
import '../../auth/data/auth_repository.dart';

class GantiPasswordScreen extends ConsumerStatefulWidget {
  const GantiPasswordScreen({super.key});

  @override
  ConsumerState<GantiPasswordScreen> createState() => _GantiPasswordScreenState();
}

class _GantiPasswordScreenState extends ConsumerState<GantiPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _ulang = TextEditingController();
  bool _proses = false;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _proses = true);
    try {
      await ref.read(authRepositoryProvider).gantiPassword(_lama.text, _baru.text);
      if (!mounted) return;
      tampilPesan(context, 'Password berhasil diganti');
      context.pop();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Password')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PasswordField(
                  controller: _lama,
                  label: 'Password lama',
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v ?? '').isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _baru,
                  label: 'Password baru',
                  helperText: 'Minimal 8 karakter',
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v ?? '').length < 8 ? 'Minimal 8 karakter' : null,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _ulang,
                  label: 'Ulangi password baru',
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _simpan(),
                  validator: (v) => v != _baru.text ? 'Password tidak sama' : null,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _proses ? null : _simpan,
                  child: _proses
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
