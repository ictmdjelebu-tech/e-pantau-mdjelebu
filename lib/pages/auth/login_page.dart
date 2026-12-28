// Login Page - Authentication screen for e-PANTAU MDJ

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/clay_button.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/motion.dart';
import '../../widgets/epantau_widgets.dart' show StatusColors;
import 'forgot_password_page.dart';
import 'register_page.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    if (!ApiClient.instance.isConfigured) {
      _showServerDialog();
      return;
    }

    setState(() => _isLoading = true);

    await ref.read(authProvider.notifier).signIn(
          _emailController.text.trim(),
          _passwordController.text,
        );

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState.error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authState.error!.replaceFirst('Exception: ', '')),
            backgroundColor: ClayColors.clayRed,
          ),
        );
        ref.read(authProvider.notifier).clearError();
      });
    }

    final busy = _isLoading || authState.isLoading;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _brandHeader(context),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                // Pull the form up so it overlaps the gradient's curved edge.
                child: Transform.translate(
                  offset: const Offset(0, -_overlap),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Reveal(
                            index: 4,
                            child: ClayCard(
                              raised: true,
                              borderRadius: 22,
                              padding:
                                  const EdgeInsets.fromLTRB(20, 24, 20, 20),
                              margin: EdgeInsets.zero,
                              child: AutofillGroup(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Semantics(
                                        header: true,
                                        child: const Text('Log masuk',
                                            style: ClayTypography.pageTitle)),
                                    const SizedBox(height: 4),
                                    const Text(
                                        'Gunakan e-mel dan kata laluan yang diberikan oleh Pentadbir Sistem.',
                                        style: ClayTypography.body),
                                    const SizedBox(height: 24),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.email
                                      ],
                                      style: const TextStyle(
                                          fontSize: 16,
                                          color: ClayColors.textPrimary),
                                      decoration: const InputDecoration(
                                        labelText: 'E-mel',
                                        hintText: 'nama@mdj.gov.my',
                                        prefixIcon: Icon(Icons.email_outlined),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Sila masukkan e-mel';
                                        }
                                        if (!value.contains('@')) {
                                          return 'E-mel tidak sah';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: !_isPasswordVisible,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password
                                      ],
                                      onFieldSubmitted: (_) =>
                                          busy ? null : _signIn(),
                                      style: const TextStyle(
                                          fontSize: 16,
                                          color: ClayColors.textPrimary),
                                      decoration: InputDecoration(
                                        labelText: 'Kata laluan',
                                        prefixIcon:
                                            const Icon(Icons.lock_outline),
                                        suffixIcon: IconButton(
                                          tooltip: _isPasswordVisible
                                              ? 'Sembunyikan kata laluan'
                                              : 'Tunjukkan kata laluan',
                                          icon: Icon(_isPasswordVisible
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined),
                                          onPressed: () => setState(() =>
                                              _isPasswordVisible =
                                                  !_isPasswordVisible),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Sila masukkan kata laluan';
                                        }
                                        return null;
                                      },
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _showForgotPasswordDialog,
                                        child: const Text('Lupa kata laluan?'),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    ClayButton(
                                      text: 'Log Masuk',
                                      icon: Icons.login,
                                      width: double.infinity,
                                      isLoading: busy,
                                      onPressed: busy ? null : _signIn,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (!ApiClient.instance.isConfigured) ...[
                            const SizedBox(height: 16),
                            _serverNotice(),
                          ],
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Belum mempunyai akaun?',
                                  style: ClayTypography.body),
                              TextButton(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            const RegisterPage())),
                                child: const Text('Mohon akaun'),
                              ),
                            ],
                          ),
                          Center(
                            child: TextButton.icon(
                              onPressed: _showServerDialog,
                              style: TextButton.styleFrom(
                                  foregroundColor: ClayColors.textSecondary),
                              icon:
                                  const Icon(Icons.settings_ethernet, size: 18),
                              label: const Text('Tetapan pelayan'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Versi ${AppConfig.appVersion} · ${AppConfig.organisation}',
                            textAlign: TextAlign.center,
                            style: ClayTypography.metadata
                                .copyWith(color: ClayColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Gradient band with the MDJ crest, product name and tagline.
  static const double _overlap = 56;

  Widget _brandHeader(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        children: [
          const Positioned.fill(child: HeroBackdrop()),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28 + _overlap),
              child: Column(
                children: [
                  Reveal(
                    child: Container(
                      width: 88,
                      height: 88,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x4D020817),
                              blurRadius: 24,
                              spreadRadius: -8,
                              offset: Offset(0, 10))
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo ${AppConfig.organisation}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Reveal(
                    index: 1,
                    child: Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 28,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Reveal(
                    index: 2,
                    child: Text(
                      AppConfig.appTitle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: ClayColors.textOnDarkMuted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Reveal(
                    index: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(ClayRadius.chip),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.20)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Row(children: [
                              SizedBox(
                                  width: 11,
                                  height: 4,
                                  child:
                                      ColoredBox(color: ClayColors.brandRed)),
                              SizedBox(
                                  width: 7,
                                  height: 4,
                                  child: ColoredBox(
                                      color: ClayColors.brandYellow)),
                            ]),
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              AppConfig.tagline,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ClayColors.brandYellow,
                                  letterSpacing: 0.6),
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
        ],
      ),
    );
  }

  Widget _serverNotice() {
    return ClayCard(
      margin: EdgeInsets.zero,
      color: StatusColors.yellowBg,
      border: Border.all(color: StatusColors.yellow.withValues(alpha: 0.3)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_outlined, color: StatusColors.yellow),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'URL pelayan e-PANTAU belum ditetapkan. Tekan "Tetapan pelayan" di bawah.',
              style: ClayTypography.body.copyWith(color: StatusColors.yellow),
            ),
          ),
        ],
      ),
    );
  }

  // Lets an admin paste the Apps Script web app URL when it was not built into the app.
  void _showServerDialog() {
    final controller = TextEditingController(text: ApiClient.instance.baseUrl);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tetapan Pelayan'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'URL aplikasi web Apps Script',
            hintText: 'https://script.google.com/macros/s/.../exec',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final url = controller.text.trim();
              if (!url.startsWith('https://') || !url.endsWith('/exec')) {
                showAppSnackBar(context,
                    message:
                        'URL mesti bermula dengan https:// dan berakhir dengan /exec',
                    isError: true);
                return;
              }
              await ApiClient.instance.setBaseUrl(url);
              if (context.mounted) Navigator.pop(context);
              if (mounted) setState(() {});
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    if (!ApiClient.instance.isConfigured) {
      _showServerDialog();
      return;
    }
    final email = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ForgotPasswordPage(initialEmail: _emailController.text.trim())),
    );
    if (email != null && mounted) {
      _emailController.text = email;
      _passwordController.clear();
    }
  }
}
