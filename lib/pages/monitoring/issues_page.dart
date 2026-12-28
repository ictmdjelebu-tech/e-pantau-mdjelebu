// Issues Page - follow-up issues (isu susulan) found during inspections.
// An inspection can be SELESAI while its issue (e.g. a broken pipe) stays open here,
// so YDP can tell "monitoring done" apart from "problem still unresolved".

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../theme/clay_theme.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

final _issueFilterProvider = StateProvider.autoDispose<IssueStatus?>((ref) => IssueStatus.open);

class IssuesPage extends ConsumerWidget {
  /// When pushed as a route (e.g. from a notification) it needs its own background.
  final bool standalone;

  const IssuesPage({super.key, this.standalone = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(_issueFilterProvider);
    final issues = ref.watch(issuesProvider(filter));

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Isu Susulan'),
        actions: [
          IconButton(tooltip: 'Muat semula', icon: const Icon(Icons.refresh), onPressed: () => ref.invalidate(issuesProvider(filter))),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                for (final s in [IssueStatus.open, IssueStatus.inProgress, IssueStatus.resolved, null])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s == null ? 'Semua' : issueStatusLabels[s]!),
                      selected: filter == s,
                      onSelected: (_) => ref.read(_issueFilterProvider.notifier).state = s,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: issues.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => EmptyMessage(icon: Icons.error_outline, message: e.toString()),
              data: (list) => list.isEmpty
                  ? EmptyMessage(icon: Icons.verified_outlined, message: filter == IssueStatus.open ? 'Tiada isu yang belum diambil tindakan.' : 'Tiada isu.')
                  : RefreshIndicator(
                      onRefresh: () async => ref.invalidate(issuesProvider(filter)),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: list.length,
                        itemBuilder: (context, i) => IssueTile(issue: list[i], onTap: () => showIssueSheet(context, list[i])),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
    return standalone ? BackgroundImage(child: scaffold) : scaffold;
  }
}

class IssueTile extends StatelessWidget {
  final IssueModel issue;
  final VoidCallback? onTap;

  const IssueTile({super.key, required this.issue, this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = StatusColors.issue(issue.status);
    return ClayCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (issue.photoUrl != null) ...[
            PhotoThumb(url: issue.photoUrl!, size: 56, onTap: onTap),
            const SizedBox(width: 12),
          ] else ...[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: StatusColors.severity(issue.severity).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.report_problem_outlined, color: StatusColors.severity(issue.severity)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(issue.title, style: ClayTypography.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text([issue.siteName, 'Dilapor oleh ${issue.reportedByName}'].where((s) => s.isNotEmpty).join(' • '), style: ClayTypography.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusPill(label: issueStatusLabels[issue.status]!, color: statusColor, background: statusColor.withValues(alpha: 0.1), dense: true),
                    StatusPill(
                      label: 'Tahap ${issueSeverityLabels[issue.severity]}',
                      color: StatusColors.severity(issue.severity),
                      background: StatusColors.severity(issue.severity).withValues(alpha: 0.08),
                      dense: true,
                    ),
                    if (issue.isOpen) Text(issue.ageDays == 0 ? 'Hari ini' : '${issue.ageDays} hari', style: ClayTypography.metadata),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showIssueSheet(BuildContext context, IssueModel issue) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: ClayColors.cardSurface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => _IssueSheet(issue: issue, controller: controller),
    ),
  );
}

class _IssueSheet extends ConsumerStatefulWidget {
  final IssueModel issue;
  final ScrollController controller;

  const _IssueSheet({required this.issue, required this.controller});

  @override
  ConsumerState<_IssueSheet> createState() => _IssueSheetState();
}

class _IssueSheetState extends ConsumerState<_IssueSheet> {
  late IssueModel issue = widget.issue;
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _update({IssueStatus? status, String? assignedTo}) async {
    setState(() => _saving = true);
    try {
      final updated = await ref.read(monitoringServiceProvider).updateIssue(issue.id, status: status, assignedTo: assignedTo, note: _note.text.trim());
      _note.clear();
      ref.invalidate(issuesProvider);
      if (mounted) setState(() => issue = updated);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _assign() async {
    final user = ref.read(currentUserProvider)!;
    final people = (await ref.read(authServiceProvider).getUsersByUnit(issue.unitId.isNotEmpty ? issue.unitId : user.unitId ?? ''))
        .where((u) => u.isOfficer || u.isHeadOfUnit)
        .toList();
    if (!mounted) return;
    final chosen = await showModalBottomSheet<UserModel>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Serahkan kepada', style: TextStyle(fontWeight: FontWeight.w600))),
            ...people.map((p) => ListTile(leading: const Icon(Icons.person_outline), title: Text(p.name), subtitle: Text(p.designation ?? ''), onTap: () => Navigator.pop(context, p))),
          ],
        ),
      ),
    );
    if (chosen != null) await _update(assignedTo: chosen.id, status: issue.status == IssueStatus.open ? IssueStatus.inProgress : null);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final canManage = user != null && (user.seesAllUnits || (user.isHeadOfUnit && user.unitId == issue.unitId));
    final canAct = canManage || user?.id == issue.assignedTo;
    final statusColor = StatusColors.issue(issue.status);

    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: ClayColors.textMuted, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        StatusPill(label: issueStatusLabels[issue.status]!, color: statusColor, background: statusColor.withValues(alpha: 0.1)),
        const SizedBox(height: 10),
        Text(issue.title, style: ClayTypography.sectionTitle.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
        if (issue.description.isNotEmpty) ...[const SizedBox(height: 8), Text(issue.description, style: ClayTypography.body.copyWith(fontSize: 13))],
        const SizedBox(height: 12),
        _info('Lokasi', issue.siteName.isEmpty ? '-' : issue.siteName),
        _info('Tahap', issueSeverityLabels[issue.severity]!),
        _info('Dilapor oleh', '${issue.reportedByName}, ${formatDateTime(issue.createdAt)}'),
        _info('Tindakan oleh', issue.assignedToName ?? 'Belum diserahkan'),
        if (issue.resolvedAt != null) _info('Diselesaikan', '${formatDateTime(issue.resolvedAt)} (${issue.resolvedBy ?? ''})'),
        if (issue.photoUrl != null) ...[const SizedBox(height: 8), PhotoThumb(url: issue.photoUrl!, size: 140)],
        if (canAct) ...[
          const Divider(height: 32),
          TextField(controller: _note, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan tindakan (pilihan)')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canManage) OutlinedButton.icon(onPressed: _saving ? null : _assign, icon: const Icon(Icons.person_add_alt), label: const Text('Serahkan')),
              if (issue.status != IssueStatus.inProgress)
                OutlinedButton.icon(onPressed: _saving ? null : () => _update(status: IssueStatus.inProgress), icon: const Icon(Icons.build_outlined), label: const Text('Dalam Tindakan')),
              if (issue.status != IssueStatus.resolved)
                ElevatedButton.icon(
                  onPressed: _saving ? null : () => _update(status: IssueStatus.resolved),
                  icon: const Icon(Icons.check),
                  label: const Text('Tandakan Selesai'),
                  style: ElevatedButton.styleFrom(backgroundColor: StatusColors.green),
                ),
              if (issue.status == IssueStatus.resolved)
                OutlinedButton.icon(onPressed: _saving ? null : () => _update(status: IssueStatus.open), icon: const Icon(Icons.undo), label: const Text('Buka Semula')),
              TextButton(onPressed: _saving ? null : () => _update(), child: const Text('Simpan catatan sahaja')),
            ],
          ),
        ],
        if (issue.actions.isNotEmpty) ...[
          const Divider(height: 32),
          const Text('Sejarah tindakan', style: ClayTypography.cardTitle),
          const SizedBox(height: 8),
          ...issue.actions.reversed.map((a) => ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.circle, size: 10, color: StatusColors.issue(a.status)),
                title: Text(a.note.isEmpty ? issueStatusLabels[a.status]! : a.note, style: ClayTypography.body.copyWith(fontSize: 13)),
                subtitle: Text('${a.byName} • ${formatDateTime(a.at)}', style: ClayTypography.metadata),
              )),
        ],
      ],
    );
  }

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: Text(label, style: ClayTypography.bodySmall)),
            Expanded(child: Text(value, style: ClayTypography.body.copyWith(fontSize: 13, color: ClayColors.textPrimary))),
          ],
        ),
      );
}
