// Unit Users Page - users within one department (or users without a department,
// such as YDP and admins, when unitId is null).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';
import 'user_form_dialog.dart';

class UnitUsersPage extends ConsumerStatefulWidget {
  final String? unitId;
  final String unitName;

  const UnitUsersPage({super.key, required this.unitId, required this.unitName});

  @override
  ConsumerState<UnitUsersPage> createState() => _UnitUsersPageState();
}

class _UnitUsersPageState extends ConsumerState<UnitUsersPage> {
  List<UserModel> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final all = await ref.read(authServiceProvider).getAllUsers();
      if (!mounted) return;
      setState(() {
        _users = all.where((u) => widget.unitId == null ? (u.unitId == null || u.unitId!.isEmpty) : u.unitId == widget.unitId).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = [UserRole.ydp, UserRole.admin, UserRole.headOfUnit, UserRole.officer];
    final sorted = [..._users]..sort((a, b) {
        final r = order.indexOf(a.role) - order.indexOf(b.role);
        return r != 0 ? r : a.name.compareTo(b.name);
      });

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.unitName),
          actions: [
            IconButton(
              tooltip: 'Tambah pengguna',
              icon: const Icon(Icons.person_add),
              onPressed: () async {
                if (await showUserFormDialog(context, ref, defaultUnitId: widget.unitId)) _loadUsers();
              },
            ),
            IconButton(tooltip: 'Muat semula', icon: const Icon(Icons.refresh), onPressed: _loadUsers),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? EmptyMessage(icon: Icons.error_outline, message: _error!, action: ElevatedButton(onPressed: _loadUsers, child: const Text('Cuba lagi')))
                : sorted.isEmpty
                    ? const EmptyMessage(icon: Icons.people_outline, message: 'Tiada pengguna dalam jabatan ini.')
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        children: sorted.map(_userCard).toList(),
                      ),
      ),
    );
  }

  Widget _userCard(UserModel user) {
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ClayAvatar(
            name: user.name,
            size: 44,
            backgroundColor: user.isActive ? ClayColors.iconBackground : StatusColors.greyBg,
            textColor: user.isActive ? ClayColors.badgeText : StatusColors.grey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: ClayTypography.cardTitle),
                Text(user.email, style: ClayTypography.bodySmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusPill(label: roleOptions[user.role]!, color: ClayColors.secondaryAccent, background: ClayColors.badgeBackground, dense: true),
                    if (!user.isActive)
                      const StatusPill(label: 'TIDAK AKTIF', color: StatusColors.red, background: StatusColors.redBg, dense: true),
                    if (user.designation != null) Text(user.designation!, style: ClayTypography.metadata),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Tindakan',
            onSelected: (value) async {
              switch (value) {
                case 'edit':
                  if (await showUserFormDialog(context, ref, user: user)) _loadUsers();
                  break;
                case 'activate':
                  await _setActive(user, true);
                  break;
                case 'deactivate':
                  await _deactivate(user);
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Kemas kini')),
              if (!user.isActive) const PopupMenuItem(value: 'activate', child: Text('Aktifkan akaun')),
              if (user.isActive) const PopupMenuItem(value: 'deactivate', child: Text('Nyahaktifkan', style: TextStyle(color: StatusColors.red))),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _setActive(UserModel user, bool active) async {
    try {
      await ref.read(authServiceProvider).updateProfile(user.id, {'isActive': active});
      if (mounted) showAppSnackBar(context, message: active ? '${user.name} diaktifkan.' : '${user.name} dinyahaktifkan.');
      _loadUsers();
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    }
  }

  Future<void> _deactivate(UserModel user) async {
    if (user.id == ref.read(currentUserProvider)?.id) {
      showAppSnackBar(context, message: 'Anda tidak boleh menyahaktifkan akaun anda sendiri.', isError: true);
      return;
    }
    final ok = await showConfirmationDialog(
      context,
      title: 'Nyahaktifkan ${user.name}?',
      message: 'Pengguna tidak dapat log masuk lagi. Rekod laporan dan sejarah tugasan dikekalkan.',
      confirmText: 'Nyahaktifkan',
      cancelText: 'Batal',
      isDangerous: true,
    );
    if (!ok) return;
    try {
      await ref.read(authServiceProvider).deleteUser(user.id);
      if (mounted) showAppSnackBar(context, message: '${user.name} dinyahaktifkan.');
      _loadUsers();
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    }
  }
}
