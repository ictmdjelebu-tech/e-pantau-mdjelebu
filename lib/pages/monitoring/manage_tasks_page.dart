// Manage Tasks Page - every monitoring task the user oversees, filterable by
// status (HIJAU / KUNING / MERAH), department and source. Ketua Jabatan and YDP
// issue new directives (Arahan) from here.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../theme/clay_theme.dart';
import '../../utils/error_helper.dart';
import '../../widgets/epantau_widgets.dart';
import 'directive_form_page.dart';
import 'task_detail_page.dart';

enum _TaskFilter { all, late, pending, onTime, completedLate, upcoming, ydp }

const _filterLabels = <_TaskFilter, String>{
  _TaskFilter.all: 'Semua',
  _TaskFilter.late: 'LEWAT',
  _TaskFilter.pending: 'BELUM SELESAI',
  _TaskFilter.onTime: 'SELESAI',
  _TaskFilter.completedLate: 'SELESAI LEWAT',
  _TaskFilter.upcoming: 'Akan Datang',
  _TaskFilter.ydp: 'Arahan YDP',
};

class ManageTasksPage extends ConsumerStatefulWidget {
  final bool initialLateOnly;

  const ManageTasksPage({super.key, this.initialLateOnly = false});

  @override
  ConsumerState<ManageTasksPage> createState() => _ManageTasksPageState();
}

class _ManageTasksPageState extends ConsumerState<ManageTasksPage> {
  late _TaskFilter _filter = widget.initialLateOnly ? _TaskFilter.late : _TaskFilter.all;
  String? _unitId;
  String _query = '';

  bool _matches(TaskModel t) {
    if (_unitId != null && t.unitId != _unitId) return false;
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      if (!('${t.title} ${t.placeLabel} ${t.assignedToName}'.toLowerCase().contains(q))) return false;
    }
    switch (_filter) {
      case _TaskFilter.all:
        return t.bucket != MonitorBucket.upcoming;
      case _TaskFilter.late:
        return t.bucket == MonitorBucket.late;
      case _TaskFilter.pending:
        return t.bucket == MonitorBucket.pending;
      case _TaskFilter.onTime:
        return t.bucket == MonitorBucket.onTime;
      case _TaskFilter.completedLate:
        return t.bucket == MonitorBucket.completedLate;
      case _TaskFilter.upcoming:
        return t.bucket == MonitorBucket.upcoming;
      case _TaskFilter.ydp:
        return t.isFromYdp;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final state = ref.watch(taskProvider);
    final units = ref.watch(allUnitsProvider);
    final unitNames = {for (final u in units) u.id: u.name};

    final tasks = state.tasks.where(_matches).toList()
      ..sort((a, b) {
        // LEWAT first, then by deadline (newest first for closed tasks)
        int rank(MonitorBucket b) => b == MonitorBucket.late ? 0 : (b == MonitorBucket.pending ? 1 : 2);
        final r = rank(a.bucket) - rank(b.bucket);
        if (r != 0) return r;
        final ad = a.dueDate ?? a.createdAt;
        final bd = b.dueDate ?? b.createdAt;
        return a.isOpen ? ad.compareTo(bd) : bd.compareTo(ad);
      });

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Tugasan'),
        actions: [
          IconButton(tooltip: 'Muat semula', icon: const Icon(Icons.refresh), onPressed: () => ref.read(taskProvider.notifier).refresh()),
        ],
      ),
      floatingActionButton: (user?.isManager ?? false)
          ? FloatingActionButton.extended(
              heroTag: 'newDirective',
              onPressed: () async {
                final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const DirectiveFormPage()));
                if (created == true) ref.read(taskProvider.notifier).refresh();
              },
              icon: const Icon(Icons.add_task),
              label: Text(user!.isYdp ? 'Arahan Khas' : 'Arahan Baharu'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari tugasan, lokasi atau pegawai',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
                if ((user?.seesAllUnits ?? false) && units.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(color: ClayColors.cardSurface, borderRadius: BorderRadius.circular(ClayRadius.input)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _unitId,
                        hint: const Text('Semua jabatan'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Semua jabatan')),
                          ...units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.code.isNotEmpty ? u.code : u.name))),
                        ],
                        onChanged: (v) => setState(() => _unitId = v),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: _TaskFilter.values
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_filterLabels[f]!),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: state.isLoading && state.tasks.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.error != null && state.tasks.isEmpty
                    ? EmptyMessage(icon: Icons.cloud_off, message: ErrorHelper.formatErrorMessage(state.error!))
                    : RefreshIndicator(
                        onRefresh: () => ref.read(taskProvider.notifier).refresh(),
                        child: tasks.isEmpty
                            ? ListView(children: const [SizedBox(height: 40), EmptyMessage(icon: Icons.inbox_outlined, message: 'Tiada tugasan untuk tapisan ini.')])
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                                itemCount: tasks.length,
                                itemBuilder: (context, i) {
                                  final t = tasks[i];
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if ((user?.seesAllUnits ?? false) && _unitId == null && unitNames[t.unitId] != null)
                                        Padding(
                                          padding: const EdgeInsets.only(left: 4, bottom: 2),
                                          child: Text(unitNames[t.unitId]!, style: ClayTypography.metadata.copyWith(color: ClayColors.textSecondary, fontWeight: FontWeight.w600)),
                                        ),
                                      TaskTile(
                                        task: t,
                                        showOfficer: true,
                                        onTap: () async {
                                          await Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailPage(taskId: t.id)));
                                          ref.read(taskProvider.notifier).refresh();
                                        },
                                      ),
                                    ],
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
