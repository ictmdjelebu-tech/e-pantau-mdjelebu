// Register Page - account request. The account stays inactive until an admin activates it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../utils/password_rules.dart';
import '../../theme/clay_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/clay_button.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/common_widgets.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _employeeIdController = TextEditingController();
  String? _selectedUnitId;
  final _designationController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _employeeIdController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata laluan tidak sepadan'),
          backgroundColor: ClayColors.clayRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final ok = await ref.read(authProvider.notifier).register(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          employeeId: _employeeIdController.text.trim(),
          unitId: _selectedUnitId,
          designation: _designationController.text.trim().isEmpty
              ? null
              : _designationController.text.trim(),
        );

    if (mounted) {
      setState(() => _isLoading = false);
      final authState = ref.read(authProvider);
      if (ok) {
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permohonan Dihantar'),
            content: const Text('Akaun anda akan diaktifkan oleh Pentadbir Sistem. Anda boleh log masuk selepas diaktifkan.'),
            actions: [ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
          ),
        );
        if (mounted) Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text((authState.error ?? '').replaceFirst('Exception: ', '')),
            backgroundColor: ClayColors.clayRed,
          ),
        );
        ref.read(authProvider.notifier).clearError();
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: const TextStyle(fontSize: 16, color: ClayColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(prefixIcon),
        suffixIcon: suffixIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return BackgroundImage(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const ClayHeaderBanner(title: 'Mohon Akaun', subtitle: 'e-PANTAU MDJ'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClayCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      color: ClayColors.iconBackground,
                      border: Border.all(color: ClayColors.primaryAccent.withValues(alpha: 0.25)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, color: ClayColors.badgeText),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Akaun baharu didaftarkan sebagai Pegawai dan perlu diaktifkan oleh Pentadbir Sistem sebelum boleh digunakan.',
                              style: ClayTypography.body.copyWith(color: ClayColors.badgeText),
                            ),
                          ),
                        ],
                      ),
                    ),

                    ClayCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          _buildTextField(
                            controller: _nameController,
                            label: 'Nama penuh',
                            prefixIcon: Icons.person_outline,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila masukkan nama';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _emailController,
                            label: 'E-mel',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila masukkan e-mel';
                              if (!value.contains('@')) return 'E-mel tidak sah';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _phoneController,
                            label: 'No. telefon',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila masukkan no. telefon';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _employeeIdController,
                            label: 'No. pekerja',
                            prefixIcon: Icons.badge_outlined,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila masukkan no. pekerja';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: ClayColors.iconBackground,
                              borderRadius: BorderRadius.circular(ClayRadius.input),
                              border: Border.all(color: ClayColors.borderColor, width: 0.5),
                            ),
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedUnitId,
                              dropdownColor: ClayColors.cardSurface,
                              decoration: const InputDecoration(
                                labelText: 'Jabatan',
                                prefixIcon: Icon(Icons.apartment_outlined),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              ),
                              style: ClayTypography.body,
                              items: ref.watch(unitProvider).units.map((unit) {
                                return DropdownMenuItem(value: unit.id, child: Text(unit.name));
                              }).toList(),
                              onChanged: (value) => setState(() => _selectedUnitId = value),
                              validator: (value) => value == null ? 'Sila pilih jabatan' : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _designationController,
                            label: 'Jawatan (pilihan)',
                            prefixIcon: Icons.work_outline,
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _passwordController,
                            label: 'Kata laluan',
                            prefixIcon: Icons.lock_outlined,
                            obscureText: !_isPasswordVisible,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                                color: ClayColors.textSecondary,
                              ),
                              onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila masukkan kata laluan';
                              return validateNewPassword(value);
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: _confirmPasswordController,
                            label: 'Sahkan kata laluan',
                            prefixIcon: Icons.lock_outline,
                            obscureText: !_isConfirmPasswordVisible,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isConfirmPasswordVisible ? Icons.visibility_off : Icons.visibility,
                                color: ClayColors.textSecondary,
                              ),
                              onPressed: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Sila sahkan kata laluan';
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          ClayButton(
                            text: 'Hantar Permohonan',
                            isLoading: _isLoading || authState.isLoading,
                            onPressed: _isLoading || authState.isLoading ? null : _register,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Sudah mempunyai akaun?', style: ClayTypography.body),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Log masuk'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
