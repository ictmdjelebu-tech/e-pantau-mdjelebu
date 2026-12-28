// Forgot Password Page - self-service reset with a 6-digit code sent by e-mail.
//
// Step 1: enter e-mail -> auth.requestReset (same answer whether or not the e-mail exists).
// Step 2: enter code + new password -> auth.confirmReset (signs the account out everywhere).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../utils/password_rules.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  final String initialEmail;

  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _obscure = true;
  int _minutes = 15;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_emailForm.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final minutes = await ref.read(authServiceProvider).requestPasswordReset(_email.text);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _minutes = minutes;
      });
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_resetForm.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).confirmPasswordReset(_email.text, _code.text, _next.text);
      if (!mounted) return;
      showAppSnackBar(context, message: 'Kata laluan telah ditetapkan semula. Sila log masuk.');
      Navigator.pop(context, _email.text.trim());
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _submit(String label, VoidCallback onPressed) => SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: _busy ? null : onPressed,
          child: _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(label),
        ),
      );

  Widget _emailStep() => Form(
        key: _emailForm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Masukkan e-mel akaun anda. Kod 6 digit akan dihantar ke e-mel tersebut.', style: ClayTypography.body.copyWith(fontSize: 13)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-mel', prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) => (v == null || !v.contains('@')) ? 'Sila masukkan e-mel yang sah' : null,
              onFieldSubmitted: (_) => _busy ? null : _sendCode(),
            ),
            const SizedBox(height: 20),
            _submit('Hantar Kod', _sendCode),
          ],
        ),
      );

  Widget _codeStep() => Form(
        key: _resetForm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jika ${_email.text.trim()} berdaftar, kod telah dihantar ke e-mel tersebut. '
              'Kod sah selama $_minutes minit. Semak juga folder Spam.',
              style: ClayTypography.body.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              decoration: const InputDecoration(labelText: 'Kod 6 digit', prefixIcon: Icon(Icons.pin_outlined)),
              validator: (v) => (v == null || v.length != 6) ? 'Masukkan kod 6 digit' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _next,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Kata laluan baharu',
                helperText: passwordHint,
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Tunjuk' : 'Sembunyi',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: validateNewPassword,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              decoration: const InputDecoration(labelText: 'Sahkan kata laluan baharu'),
              validator: (v) => v != _next.text ? 'Kata laluan tidak sepadan' : null,
            ),
            const SizedBox(height: 20),
            _submit('Tetapkan Kata Laluan', _reset),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => setState(() => _codeSent = false),
                child: const Text('Tiada kod? Hantar kod baharu'),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Lupa Kata Laluan')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              shrinkWrap: true,
              children: [PanelCard(child: _codeSent ? _codeStep() : _emailStep())],
            ),
          ),
        ),
      ),
    );
  }
}
