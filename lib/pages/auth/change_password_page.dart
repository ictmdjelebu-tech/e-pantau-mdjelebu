// Change Password Page - required on first login (temporary password set by admin)
// and available from the profile page. The server signs out the user's other devices
// and e-mails a notice.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../utils/password_rules.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  final bool forced;

  const ChangePasswordPage({super.key, this.forced = false});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).changePassword(_current.text, _next.text);
      if (!mounted) return;
      showAppSnackBar(context, message: 'Kata laluan berjaya ditukar. Peranti lain telah dilog keluar.');
      if (!widget.forced) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Tukar Kata Laluan'),
          automaticallyImplyLeading: !widget.forced,
          actions: [
            if (widget.forced)
              TextButton(onPressed: () => ref.read(authProvider.notifier).signOut(), child: const Text('Log keluar')),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              shrinkWrap: true,
              children: [
                PanelCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.forced) ...[
                          Text('Sila tukar kata laluan sementara anda sebelum meneruskan.', style: ClayTypography.body.copyWith(fontSize: 13)),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _current,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'Kata laluan semasa',
                            suffixIcon: IconButton(
                              tooltip: _obscure ? 'Tunjuk' : 'Sembunyi',
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _next,
                          obscureText: _obscure,
                          decoration: const InputDecoration(labelText: 'Kata laluan baharu', helperText: passwordHint),
                          validator: (v) {
                            final problem = validateNewPassword(v);
                            if (problem != null) return problem;
                            if (v == _current.text) return 'Mesti berbeza daripada kata laluan semasa';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirm,
                          obscureText: _obscure,
                          decoration: const InputDecoration(labelText: 'Sahkan kata laluan baharu'),
                          validator: (v) => v != _next.text ? 'Kata laluan tidak sepadan' : null,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _saving ? null : _save,
                            child: _saving
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Simpan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
