// User Form Dialog - create / edit a user account (Admin only), plus password reset.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../utils/password_rules.dart';
import '../../widgets/common_widgets.dart';

const roleOptions = <UserRole, String>{
  UserRole.officer: 'Pegawai',
  UserRole.headOfUnit: 'Ketua Jabatan',
  UserRole.ydp: 'Yang Dipertua (YDP)',
  UserRole.admin: 'Pentadbir Sistem',
};

/// Returns true when a user was saved.
Future<bool> showUserFormDialog(BuildContext context, WidgetRef ref, {UserModel? user, String? defaultUnitId}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _UserFormDialog(user: user, defaultUnitId: defaultUnitId),
  );
  return saved ?? false;
}

class _UserFormDialog extends ConsumerStatefulWidget {
  final UserModel? user;
  final String? defaultUnitId;

  const _UserFormDialog({this.user, this.defaultUnitId});

  @override
  ConsumerState<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends ConsumerState<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user?.name ?? '');
  late final _email = TextEditingController(text: widget.user?.email ?? '');
  late final _phone = TextEditingController(text: widget.user?.phoneNumber ?? '');
  late final _employeeId = TextEditingController(text: widget.user?.employeeId ?? '');
  late final _designation = TextEditingController(text: widget.user?.designation ?? '');
  final _password = TextEditingController();
  late UserRole _role = widget.user?.role ?? UserRole.officer;
  late String? _unitId = widget.user?.unitId ?? widget.defaultUnitId;
  late bool _isActive = widget.user?.isActive ?? true;
  bool _saving = false;

  bool get _isEdit => widget.user != null;
  bool get _needsUnit => _role == UserRole.officer || _role == UserRole.headOfUnit;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _employeeId, _designation, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final auth = ref.read(authServiceProvider);
    try {
      if (_isEdit) {
        await auth.updateProfile(widget.user!.id, {
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'phoneNumber': _opt(_phone),
          'employeeId': _opt(_employeeId),
          'designation': _opt(_designation),
          'role': UserModel.roleToString(_role),
          'unitId': _needsUnit ? _unitId : null,
          'isActive': _isActive,
        });
      } else {
        await auth.createUser(
          email: _email.text.trim(),
          password: _password.text,
          name: _name.text.trim(),
          role: _role,
          unitId: _needsUnit ? _unitId : null,
          phoneNumber: _opt(_phone),
          employeeId: _opt(_employeeId),
          designation: _opt(_designation),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(allUnitsProvider);
    return AlertDialog(
      title: Text(_isEdit ? 'Kemas Kini ${widget.user!.name}' : 'Pengguna Baharu'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama penuh *', prefixIcon: Icon(Icons.person)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-mel (untuk log masuk) *', prefixIcon: Icon(Icons.email)),
                  validator: (v) => (v == null || !v.contains('@')) ? 'E-mel tidak sah' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Peranan', prefixIcon: Icon(Icons.security)),
                  items: roleOptions.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() => _role = v ?? _role),
                ),
                if (_needsUnit) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: units.any((u) => u.id == _unitId) ? _unitId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jabatan *', prefixIcon: Icon(Icons.apartment)),
                    items: units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setState(() => _unitId = v),
                    validator: (v) => v == null ? 'Pilih jabatan' : null,
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(controller: _designation, decoration: const InputDecoration(labelText: 'Jawatan', prefixIcon: Icon(Icons.work))),
                const SizedBox(height: 12),
                TextFormField(controller: _employeeId, decoration: const InputDecoration(labelText: 'No. Pekerja', prefixIcon: Icon(Icons.badge))),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'No. Telefon', prefixIcon: Icon(Icons.phone)),
                ),
                if (!_isEdit) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    decoration: const InputDecoration(
                      labelText: 'Kata laluan sementara *',
                      prefixIcon: Icon(Icons.lock),
                      helperText: 'Pengguna perlu menukarnya semasa log masuk pertama.',
                    ),
                    validator: validateNewPassword,
                  ),
                ],
                if (_isEdit)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Akaun aktif'),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}

// There is no admin password reset: users reset their own password with
// "Lupa kata laluan?" on the login screen (a code is e-mailed to them).
