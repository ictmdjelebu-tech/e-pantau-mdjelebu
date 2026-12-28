// Task Detail Page - full record of one monitoring task: status, report (photos, GPS),
// follow-up issues and change history. Officers start the inspection from here;
// Ketua Jabatan / YDP can reassign, reschedule or cancel with a recorded reason.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../utils/error_helper.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';
import '../officer/check_in_page.dart';
import '../officer/inspection_page.dart';
import 'issues_page.dart';

bool canManageTask(UserModel? user, TaskModel task) {
  if (user == null) return false;
  return user.seesAllUnits || (user.isHeadOfUnit && user.unitId == task.unitId);
}

class TaskDetailPage extends ConsumerWidget {
  final String taskId;

  const TaskDetailPage({super.key, required this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(taskDetailProvider(taskId));
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Butiran Tugasan'),
          actions: [
            IconButton(
              tooltip: 'Muat semula',
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(taskDetailProvider(taskId)),
            ),
          ],
        ),
        body: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyMessage(
            icon: Icons.error_outline,
            message: ErrorHelper.formatErrorMessage(e.toString()),
            action: ElevatedButton(onPressed: () => ref.invalidate(taskDetailProvider(taskId)), child: const Text('Cuba lagi')),
          ),
          data: (d) => RefreshIndicator(
            onRefresh: () async => ref.invalidate(taskDetailProvider(taskId)),
            child: _DetailBody(detail: d),
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  final TaskDetail detail;

  const _DetailBody({required this.detail});

  TaskModel get task => detail.task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isAssignee = user?.id == task.assignedTo;
    final canManage = canManageTask(user, task);
    final report = detail.report;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _header(),
        if (isAssignee && task.isOpen) _assigneeActions(context, ref),
        PanelCard(
          title: 'Maklumat Tugasan',
          child: Column(
            children: [
              _row(Icons.category_outlined, 'Jenis', task.isDirective ? (task.isFromYdp ? 'Arahan Khas YDP' : 'Arahan') : 'Pemantauan berjadual'),
              if ((task.category ?? '').isNotEmpty) _row(Icons.label_outline, 'Kategori', task.category!),
              if (task.placeLabel.isNotEmpty) _row(Icons.place_outlined, 'Lokasi', task.placeLabel),
              _row(Icons.person_outline, 'Pegawai', task.assignedToName),
              if (task.assignedByName.isNotEmpty) _row(Icons.assignment_ind_outlined, 'Ditetapkan oleh', task.assignedByName),
              if (task.startAt != null && task.isDirective == false) _row(Icons.play_circle_outline, 'Dibuka', formatDateTime(task.startAt)),
              _row(Icons.event_outlined, 'Tarikh akhir', task.dueDate == null ? '-' : '${formatDateWithDay(task.dueDate)}, ${formatTime(task.dueDate)}',
                  valueColor: task.bucket == MonitorBucket.late ? StatusColors.red : null),
              if (task.completedAt != null) _row(Icons.task_alt, 'Diselesaikan', formatDateTime(task.completedAt),
                  valueColor: task.completedLate ? StatusColors.orange : StatusColors.green),
              _row(Icons.flag_outlined, 'Keutamaan', task.priorityDisplayName),
              _row(Icons.verified_outlined, 'Bukti diperlukan', _evidenceLabel()),
            ],
          ),
        ),
        if (task.description.isNotEmpty)
          PanelCard(title: 'Arahan / Penerangan', child: Text(task.description, style: ClayTypography.body.copyWith(fontSize: 13))),
        if (report != null) _reportPanel(report),
        if (detail.issues.isNotEmpty) _issuesPanel(context),
        if (canManage && task.isOpen) _managerActions(context, ref),
        if (detail.changes.isNotEmpty || task.progressUpdates.isNotEmpty) _historyPanel(),
      ],
    );
  }

  String _evidenceLabel() {
    final parts = <String>[];
    if (task.requirePhoto) parts.add('Gambar (min. ${task.minPhotos < 1 ? 1 : task.minPhotos})');
    if (task.requireGps) parts.add('Lokasi GPS');
    parts.add('Laporan');
    return parts.join(' + ');
  }

  Widget _header() {
    final color = StatusColors.of(task.bucket);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StatusColors.bgOf(task.bucket),
        borderRadius: BorderRadius.circular(ClayRadius.card),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TaskStatusPill(task: task),
          const SizedBox(height: 10),
          Text(task.title, style: ClayTypography.sectionTitle.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
          if (task.isOpen && task.dueDate != null && task.hasStarted) ...[
            const SizedBox(height: 6),
            Text(formatDeadline(task.dueDate), style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
          if (!task.hasStarted && task.startAt != null) ...[
            const SizedBox(height: 6),
            Text('Tugasan ini dibuka pada ${formatDateWithDay(task.startAt)}.', style: ClayTypography.body),
          ],
        ],
      ),
    );
  }

  Widget _assigneeActions(BuildContext context, WidgetRef ref) {
    if (!task.hasStarted) return const SizedBox.shrink();
    if (task.taskType == TaskType.locationCheckIn) {
      return _bigButton(
        icon: Icons.my_location,
        label: 'KONGSI LOKASI SEKARANG',
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => CheckInPage(taskId: task.id)));
          ref.invalidate(taskDetailProvider(task.id));
        },
      );
    }
    if (task.needsReport) {
      return _bigButton(
        icon: Icons.play_arrow_rounded,
        label: 'MULA PEMANTAUAN',
        onPressed: () async {
          final done = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => InspectionPage(task: task)));
          if (done == true) {
            ref.invalidate(taskDetailProvider(task.id));
            ref.read(taskProvider.notifier).refresh();
          }
        },
      );
    }
    return _bigButton(
      icon: Icons.task_alt,
      label: 'TANDAKAN SELESAI',
      onPressed: () async {
        final notes = await askReason(context, title: 'Catatan penyelesaian', hint: 'Ringkasan kerja yang dibuat');
        if (notes == null) return;
        await ref.read(taskProvider.notifier).updateTaskStatus(task.id, TaskStatus.completed, notes: notes);
        final error = ref.read(taskProvider).error;
        if (!context.mounted) return;
        showAppSnackBar(context, message: error == null ? 'Tugasan ditandakan selesai.' : ErrorHelper.formatErrorMessage(error), isError: error != null);
        ref.invalidate(taskDetailProvider(task.id));
      },
    );
  }

  Widget _bigButton({required IconData icon, required String label, required VoidCallback onPressed}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 26),
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          style: ElevatedButton.styleFrom(
            backgroundColor: StatusColors.green,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }

  Widget _reportPanel(InspectionReport r) {
    final gpsColor = r.isMocked
        ? StatusColors.red
        : r.withinRadius == null
            ? StatusColors.grey
            : (r.withinRadius! ? StatusColors.green : StatusColors.orange);
    final gpsText = !r.hasGps
        ? 'Tiada GPS'
        : r.isMocked
            ? 'LOKASI PALSU DIKESAN'
            : r.distanceMeters == null
                ? 'GPS direkod'
                : (r.withinRadius! ? 'Di lokasi (${r.distanceMeters} m)' : '${r.distanceMeters} m dari lokasi');
    return PanelCard(
      title: 'Laporan Pemeriksaan',
      action: r.submittedLate
          ? const StatusPill(label: 'DIHANTAR LEWAT', color: StatusColors.orange, background: StatusColors.orangeBg, dense: true)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(Icons.person_outline, 'Pegawai', r.officerName),
          if (r.startedAt != null) _row(Icons.play_circle_outline, 'Mula', formatDateTime(r.startedAt)),
          _row(Icons.send_outlined, 'Dihantar', formatDateTime(r.submittedAt)),
          _row(Icons.fact_check_outlined, 'Keadaan', conditionLabels[r.condition]!,
              valueColor: r.condition == SiteCondition.perluTindakan ? StatusColors.red : (r.condition == SiteCondition.baik ? StatusColors.green : StatusColors.orange)),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(Icons.gps_fixed, size: 18, color: ClayColors.textSecondary),
                const SizedBox(width: 10),
                const SizedBox(width: 104, child: Text('GPS', style: ClayTypography.bodySmall)),
                Expanded(child: StatusPill(label: gpsText, color: gpsColor, background: gpsColor.withValues(alpha: 0.1), dense: true)),
              ],
            ),
          ),
          if (r.hasGps)
            _row(Icons.pin_drop_outlined, 'Koordinat',
                '${r.latitude!.toStringAsFixed(5)}, ${r.longitude!.toStringAsFixed(5)}${r.accuracy != null ? ' (±${r.accuracy!.round()} m)' : ''}'),
          if (r.address.isNotEmpty) _row(Icons.map_outlined, 'Alamat', r.address),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Catatan', style: ClayTypography.bodySmall.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(r.notes, style: ClayTypography.body.copyWith(fontSize: 13)),
          ],
          if (r.photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Gambar (${r.photos.length})', style: ClayTypography.bodySmall.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: r.photos.map((u) => PhotoThumb(url: u, size: 96)).toList()),
          ],
        ],
      ),
    );
  }

  Widget _issuesPanel(BuildContext context) {
    return PanelCard(
      title: 'Isu Susulan (${detail.issues.length})',
      child: Column(
        children: detail.issues
            .map((i) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.report_problem_outlined, color: StatusColors.severity(i.severity)),
                  title: Text(i.title, style: ClayTypography.cardTitle),
                  subtitle: Text('${issueSeverityLabels[i.severity]} • ${i.assignedToName ?? 'Belum diserahkan'}', style: ClayTypography.bodySmall),
                  trailing: StatusPill(
                    label: issueStatusLabels[i.status]!,
                    color: StatusColors.issue(i.status),
                    background: StatusColors.issue(i.status).withValues(alpha: 0.1),
                    dense: true,
                  ),
                  onTap: () => showIssueSheet(context, i),
                ))
            .toList(),
      ),
    );
  }

  Widget _managerActions(BuildContext context, WidgetRef ref) {
    return PanelCard(
      title: 'Tindakan Ketua Jabatan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gunakan jika pegawai bercuti atau mempunyai tugasan rasmi lain. Sebab akan direkodkan supaya notifikasi kelewatan tidak dikeluarkan secara tidak tepat.',
            style: ClayTypography.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Tukar Pegawai'),
                onPressed: () => _reassign(context, ref),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_repeat),
                label: const Text('Jadual Semula'),
                onPressed: () => _reschedule(context, ref),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.block, color: StatusColors.red),
                label: const Text('Batalkan', style: TextStyle(color: StatusColors.red)),
                onPressed: () => _cancel(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, WidgetRef ref, Future<TaskModel> Function() action, String success) async {
    try {
      final updated = await action();
      ref.read(taskProvider.notifier).applyUpdate(updated);
      ref.invalidate(taskDetailProvider(task.id));
      if (context.mounted) showAppSnackBar(context, message: success);
    } on ApiException catch (e) {
      if (context.mounted) showAppSnackBar(context, message: e.message, isError: true);
    } catch (e) {
      if (context.mounted) showAppSnackBar(context, message: ErrorHelper.formatErrorMessage(e.toString()), isError: true);
    }
  }

  Future<void> _reassign(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserProvider);
    final authService = ref.read(authServiceProvider);
    List<UserModel> people;
    try {
      people = user!.isHeadOfUnit ? await authService.getUsersByUnit(user.unitId!) : await authService.getUsersByUnit(task.unitId);
    } catch (e) {
      if (context.mounted) showAppSnackBar(context, message: ErrorHelper.formatErrorMessage(e.toString()), isError: true);
      return;
    }
    people = people.where((u) => u.id != task.assignedTo && (u.isOfficer || u.isHeadOfUnit)).toList();
    if (!context.mounted) return;
    if (people.isEmpty) {
      showAppSnackBar(context, message: 'Tiada pegawai lain dalam jabatan ini.', isError: true);
      return;
    }
    final chosen = await showModalBottomSheet<UserModel>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Pilih pegawai ganti', style: TextStyle(fontWeight: FontWeight.w600))),
            ...people.map((p) => ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(p.name),
                  subtitle: Text(p.designation ?? p.roleDisplayName),
                  onTap: () => Navigator.pop(context, p),
                )),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    final reason = await askReason(context, title: 'Sebab tukar pegawai', hint: 'Contoh: ${task.assignedToName} bercuti tahunan');
    if (reason == null || !context.mounted) return;
    await _run(context, ref, () => ref.read(taskServiceProvider).reassign(task.id, assignedTo: chosen.id, reason: reason),
        'Tugasan diserahkan kepada ${chosen.name}.');
  }

  Future<void> _reschedule(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final initial = (task.dueDate != null && task.dueDate!.isAfter(now)) ? task.dueDate! : now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Tarikh akhir baharu',
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(task.dueDate ?? DateTime(now.year, now.month, now.day, 17)),
      helpText: 'Masa akhir',
    );
    if (time == null || !context.mounted) return;
    final due = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!due.isAfter(now)) {
      showAppSnackBar(context, message: 'Tarikh akhir baharu mesti pada masa hadapan.', isError: true);
      return;
    }
    final reason = await askReason(context, title: 'Sebab jadual semula', hint: 'Contoh: Pegawai menghadiri mesyuarat rasmi');
    if (reason == null || !context.mounted) return;
    await _run(context, ref, () => ref.read(taskServiceProvider).reschedule(task.id, dueDate: due, reason: reason),
        'Tarikh akhir baharu: ${formatDateTime(due)}');
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await askReason(context, title: 'Sebab pembatalan');
    if (reason == null || !context.mounted) return;
    await _run(context, ref, () => ref.read(taskServiceProvider).cancel(task.id, reason: reason), 'Tugasan dibatalkan.');
  }

  Widget _historyPanel() {
    final entries = <(DateTime, String, String)>[
      ...task.progressUpdates.map((p) => (p.timestamp, _progressTitle(p.status), p.notes)),
      ...detail.changes.map((c) => (
            c.createdAt,
            '${c.actionLabel} oleh ${c.byName}',
            [if (c.fromValue.isNotEmpty || c.toValue.isNotEmpty) '${c.fromValue} → ${c.toValue}', if (c.reason.isNotEmpty) 'Sebab: ${c.reason}'].join('\n'),
          )),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return PanelCard(
      title: 'Sejarah',
      child: Column(
        children: entries
            .map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(Icons.circle, size: 8, color: ClayColors.primaryAccent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.$2, style: ClayTypography.cardTitle.copyWith(fontSize: 13)),
                            if (e.$3.isNotEmpty) Text(e.$3, style: ClayTypography.bodySmall),
                            Text(formatDateTime(e.$1), style: ClayTypography.metadata),
                          ],
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }

  String _progressTitle(TaskStatus s) {
    switch (s) {
      case TaskStatus.completed:
        return 'Selesai';
      case TaskStatus.late:
        return 'Ditandakan LEWAT oleh sistem';
      case TaskStatus.cancelled:
        return 'Dibatalkan';
      case TaskStatus.inProgress:
        return 'Sedang dilaksana';
      case TaskStatus.pending:
        return 'Kemas kini';
    }
  }

  Widget _row(IconData icon, String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: ClayColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(width: 104, child: Text(label, style: ClayTypography.bodySmall)),
          Expanded(
            child: Text(value,
                style: ClayTypography.body.copyWith(fontSize: 13, color: valueColor ?? ClayColors.textPrimary, fontWeight: valueColor != null ? FontWeight.w600 : null)),
          ),
        ],
      ),
    );
  }
}
