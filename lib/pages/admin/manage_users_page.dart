// Manage Users Page - Admin user management grouped by department

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_status_chip.dart';
import '../../widgets/epantau_widgets.dart';
import 'unit_users_page.dart';
import 'user_form_dialog.dart';

class ManageUsersPage extends ConsumerStatefulWidget {
  const ManageUsersPage({super.key});

  @override
  ConsumerState<ManageUsersPage> createState() => _ManageUsersPageState();
}

class _ManageUsersPageState extends ConsumerState<ManageUsersPage> {
  List<UserModel> _users = [];
  bool _isLoading = true;
  String? _error;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final users = await ref.read(authServiceProvider).getAllUsers();
      if (!mounted) return;
      setState(() {
        _users = users;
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

  Future<void> _openUnit(String? unitId, String name) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => UnitUsersPage(unitId: unitId, unitName: name)));
    _loadUsers();
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(allUnitsProvider);
    final query = _searchController.text.trim().toLowerCase();
    final pending = _users.where((u) => !u.isActive).toList();
    final matches = query.isEmpty
        ? <UserModel>[]
        : _users.where((u) => '${u.name} ${u.email} ${u.employeeId ?? ''}'.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Pengurusan Pengguna'),
        actions: [
          IconButton(
            tooltip: 'Tambah pengguna',
            icon: const Icon(Icons.person_add),
            onPressed: () async {
              if (await showUserFormDialog(context, ref)) _loadUsers();
            },
          ),
          IconButton(tooltip: 'Muat semula', icon: const Icon(Icons.refresh), onPressed: _loadUsers),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama, e-mel atau no. pekerja',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: _searchController.clear) : null,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? EmptyMessage(icon: Icons.error_outline, message: _error!, action: ElevatedButton(onPressed: _loadUsers, child: const Text('Cuba lagi')))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        children: query.isNotEmpty
                            ? (matches.isEmpty
                                ? [const EmptyMessage(icon: Icons.search_off, message: 'Tiada pengguna sepadan.')]
                                : matches.map((u) => _matchTile(u, units)).toList())
                            : [
                                if (pending.isNotEmpty)
                                  _groupCard(
                                    icon: Icons.hourglass_top,
                                    title: 'Tidak aktif / menunggu pengaktifan',
                                    count: pending.length,
                                    color: StatusColors.orange,
                                    onTap: () => _showPending(pending),
                                  ),
                                _groupCard(
                                  icon: Icons.account_balance,
                                  title: 'Pengurusan (YDP & Pentadbir)',
                                  count: _users.where((u) => u.unitId == null || u.unitId!.isEmpty).length,
                                  onTap: () => _openUnit(null, 'Pengurusan (YDP & Pentadbir)'),
                                ),
                                ...units.map((unit) => _groupCard(
                                      icon: Icons.apartment,
                                      title: unit.name,
                                      count: _users.where((u) => u.unitId == unit.id).length,
                                      onTap: () => _openUnit(unit.id, unit.name),
                                    )),
                              ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard({required IconData icon, required String title, required int count, required VoidCallback onTap, Color color = ClayColors.primaryAccent}) {
    return ClayCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: ClayTypography.cardTitle)),
          const SizedBox(width: 8),
          ClayStatusChip(label: '$count'),
          const Icon(Icons.chevron_right, color: ClayColors.textMuted),
        ],
      ),
    );
  }

  Widget _matchTile(UserModel u, List<UnitModel> units) {
    final unitName = units.where((x) => x.id == u.unitId).firstOrNull?.name ?? 'Pengurusan';
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 8),
      onTap: () => _openUnit(u.unitId?.isEmpty ?? true ? null : u.unitId, unitName),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(u.name),
        subtitle: Text('${u.email}\n${roleOptions[u.role]} • $unitName'),
        isThreeLine: true,
      ),
    );
  }

  void _showPending(List<UserModel> pending) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Akaun tidak aktif', style: TextStyle(fontWeight: FontWeight.w600))),
            ...pending.map((u) => ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(u.name),
                  subtitle: Text(u.email),
                  trailing: TextButton(
                    child: const Text('Aktifkan'),
                    onPressed: () async {
                      Navigator.pop(context);
                      await ref.read(authServiceProvider).updateProfile(u.id, {'isActive': true});
                      _loadUsers();
                    },
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
