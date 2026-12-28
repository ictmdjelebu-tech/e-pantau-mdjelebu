// Manage Units Page - Admin unit management

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../providers/providers.dart';
import '../../services/unit_service.dart';
import '../../models/models.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';

class ManageUnitsPage extends ConsumerStatefulWidget {
  const ManageUnitsPage({super.key});

  @override
  ConsumerState<ManageUnitsPage> createState() => _ManageUnitsPageState();
}

class _ManageUnitsPageState extends ConsumerState<ManageUnitsPage> {
  final UnitService _unitService = UnitService();
  final Map<String, int> _officerCounts = {};
  bool _countsFetched = false;

  Future<void> _loadCounts(List units) async {
    if (units.isEmpty) return;
    _countsFetched = true;
    for (final unit in units) {
      try {
        final officers = await _unitService.getUnitOfficers(unit.id);
        if (mounted) {
          setState(() => _officerCounts[unit.id] = officers.length);
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final unitState = ref.watch(unitProvider);
    final units = unitState.units;

    if (!_countsFetched && units.isNotEmpty && !unitState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadCounts(units));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Urus Jabatan'),
        actions: [
          ClayHeaderAction(
            icon: Icons.add,
            semanticLabel: 'Tambah jabatan',
            onPressed: () => _showAddUnitDialog(context),
          ),
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: () async {
              setState(() {
                _countsFetched = false;
                _officerCounts.clear();
              });
              await ref.read(unitProvider.notifier).refresh();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: unitState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : units.isEmpty
              ? Center(
                  child: Text('Belum ada jabatan', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: units.length,
                  itemBuilder: (context, index) {
                    final unit = units[index];
                    return ClayCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: ClayColors.primaryAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.business, color: ClayColors.primaryAccent, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(unit.name, style: ClayTypography.cardTitle),
                                Text(
                                  'Kod: ${unit.code} • Pegawai: ${_officerCounts[unit.id] ?? unit.officerCount}',
                                  style: ClayTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showEditUnitDialog(context, unit);
                              } else if (value == 'delete') {
                                _confirmDeleteUnit(context, unit);
                              }
                            },
                            icon: const Icon(Icons.more_vert, color: ClayColors.textSecondary),
                            itemBuilder: (context) => [
                              const PopupMenuItem(value: 'edit', child: Text('Kemas kini')),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Nyahaktif', style: TextStyle(color: ClayColors.clayRed)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  void _showAddUnitDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Jabatan Baharu'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(controller: nameController, label: 'Nama jabatan', prefixIcon: Icons.business),
              const SizedBox(height: 16),
              _buildDialogField(controller: descriptionController, label: 'Keterangan', prefixIcon: Icons.description, maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  await ref.read(unitProvider.notifier).addUnit(
                    name: nameController.text.trim(),
                    description: descriptionController.text.trim(),
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Jabatan ditambah'),
                        backgroundColor: ClayColors.secondaryAccent,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ralat: ${e.toString()}'),
                        backgroundColor: ClayColors.clayRed,
                      ),
                    );
                  }
                }
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _showEditUnitDialog(BuildContext context, UnitModel unit) {
    final nameController = TextEditingController(text: unit.name);
    final descriptionController = TextEditingController(text: unit.description ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kemas Kini Jabatan'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(controller: nameController, label: 'Nama jabatan', prefixIcon: Icons.business),
              const SizedBox(height: 16),
              _buildDialogField(controller: descriptionController, label: 'Keterangan', prefixIcon: Icons.description, maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                try {
                  final updated = unit.copyWith(
                    name: nameController.text.trim(),
                    description: descriptionController.text.trim(),
                  );
                  await ref.read(unitProvider.notifier).updateUnit(updated);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Jabatan dikemas kini'),
                        backgroundColor: ClayColors.secondaryAccent,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ralat: ${e.toString()}'),
                        backgroundColor: ClayColors.clayRed,
                      ),
                    );
                  }
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteUnit(BuildContext context, UnitModel unit) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nyahaktif jabatan?'),
        content: Text(
          'Nyahaktif "${unit.name}"? Jabatan akan ditanda tidak aktif dan rekod lama dikekalkan.',
          style: ClayTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(unitProvider.notifier).deleteUnit(unit.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Jabatan dinyahaktif'),
                      backgroundColor: ClayColors.secondaryAccent,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ralat: ${e.toString()}'),
                      backgroundColor: ClayColors.clayRed,
                    ),
                  );
                }
              }
            },
            child: const Text('Nyahaktif'),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogField({
    required TextEditingController controller,
    required String label,
    required IconData prefixIcon,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: ClayColors.iconBackground,
        borderRadius: BorderRadius.circular(ClayRadius.input),
        border: Border.all(color: ClayColors.borderColor, width: 0.5),
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: ClayTypography.body,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(prefixIcon, color: ClayColors.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) return 'Sila masukkan $label';
          return null;
        },
      ),
    );
  }
}
