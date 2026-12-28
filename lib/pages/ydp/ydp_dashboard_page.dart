// YDP Dashboard - PERINGKAT 4. YDP sees compliance at a glance instead of opening
// every report: totals, HIJAU / KUNING / MERAH counts, late tasks, department
// performance, officers with outstanding work, most-missed sites and open issues.
// Heads of department get the same view scoped to their own department.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../theme/clay_theme.dart';
import '../../utils/error_helper.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/motion.dart';
import '../monitoring/issues_page.dart';
import '../monitoring/manage_tasks_page.dart';
import '../monitoring/task_detail_page.dart';
import '../notifications_page.dart';

class YdpDashboardPage extends ConsumerStatefulWidget {
  const YdpDashboardPage({super.key});

  @override
  ConsumerState<YdpDashboardPage> createState() => _YdpDashboardPageState();
}

class _YdpDashboardPageState extends ConsumerState<YdpDashboardPage> {
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(AppConfig.dashboardRefreshInterval,
        (_) => ref.invalidate(dashboardSummaryProvider));
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final filter = ref.watch(dashboardFilterProvider);
    final units = ref.watch(allUnitsProvider);
    final unread = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
        child: ListView(
          padding: const EdgeInsets.only(bottom: ClaySpacing.lg),
          children: [
            HeroHeader(
              eyebrow: 'Dashboard e-PANTAU MDJ',
              title: user?.isYdp ?? false
                  ? 'Yang Dipertua'
                  : (user?.name ?? '').split(' ').first,
              subtitle: AppConfig.tagline,
              avatarText: initialsOf(user?.name),
              actions: [
                ClayHeaderAction(
                    icon: Icons.refresh,
                    semanticLabel: 'Muat semula',
                    onPressed: () => ref.invalidate(dashboardSummaryProvider)),
                ClayHeaderAction(
                  icon: Icons.notifications_outlined,
                  semanticLabel: 'Notifikasi',
                  badge: unread > 0 ? CountBadge(unread) : null,
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NotificationsPage())),
                ),
              ],
              bottom: summary.maybeWhen(
                data: (s) => ComplianceHero(summary: s),
                orElse: () => const GlassPanel(child: SizedBox(height: 104)),
              ),
              overlap: ClayCard(
                raised: true,
                margin: EdgeInsets.zero,
                borderRadius: 20,
                padding: const EdgeInsets.all(12),
                child: _filters(user, filter, units),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: summary.when(
                loading: () => const SkeletonList(count: 4, itemHeight: 120),
                error: (e, _) => EmptyMessage(
                  icon: Icons.cloud_off,
                  message: ErrorHelper.formatErrorMessage(e.toString()),
                  action: ElevatedButton(
                      onPressed: () => ref.invalidate(dashboardSummaryProvider),
                      child: const Text('Cuba lagi')),
                ),
                data: (s) => _DashboardBody(
                    summary: s,
                    showUnits:
                        (user?.seesAllUnits ?? false) && filter.unitId == null),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filters(
      UserModel? user, DashboardFilter filter, List<UnitModel> units) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: DashboardPeriod.values
                .map((p) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(dashboardPeriodLabels[p]!),
                        selected: filter.period == p,
                        onSelected: (_) => ref
                            .read(dashboardFilterProvider.notifier)
                            .state = filter.copyWith(period: p),
                      ),
                    ))
                .toList(),
          ),
        ),
        if ((user?.seesAllUnits ?? false) && units.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
                color: ClayColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(ClayRadius.input),
                border: Border.all(color: ClayColors.borderColor)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: filter.unitId,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('Semua jabatan')),
                  ...units.map((u) => DropdownMenuItem(
                      value: u.id,
                      child: Text(u.name, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (v) =>
                    ref.read(dashboardFilterProvider.notifier).state = v == null
                        ? filter.copyWith(clearUnit: true)
                        : filter.copyWith(unitId: v),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardBody extends StatelessWidget {
  final DashboardSummary summary;
  final bool showUnits;

  const _DashboardBody({required this.summary, required this.showUnits});

  @override
  Widget build(BuildContext context) {
    final t = summary.totals;

    void openTasks({bool lateOnly = false}) => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => BackgroundImage(
                  child: ManageTasksPage(initialLateOnly: lateOnly))),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: staggered(startIndex: 3, [
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            KpiTile(
                value: '${t.total}',
                label: 'Jumlah tugasan',
                color: ClayColors.secondaryAccent,
                background: ClayColors.cardSurface,
                icon: Icons.assignment_outlined,
                onTap: openTasks),
            KpiTile(
                value: '${t.onTime}',
                label: 'SELESAI mengikut jadual',
                color: StatusColors.green,
                background: StatusColors.greenBg,
                icon: Icons.check_circle),
            KpiTile(
                value: '${t.pending}',
                label: 'BELUM SELESAI (dalam tempoh)',
                color: StatusColors.yellow,
                background: StatusColors.yellowBg,
                icon: Icons.schedule),
            KpiTile(
                value: '${t.late}',
                label: 'LEWAT (tidak dilaksana)',
                color: StatusColors.red,
                background: StatusColors.redBg,
                icon: Icons.error,
                onTap: () => openTasks(lateOnly: true)),
            KpiTile(
                value: '${t.completedLate}',
                label: 'Selesai tetapi lewat',
                color: StatusColors.orange,
                background: StatusColors.orangeBg,
                icon: Icons.history_toggle_off),
            KpiTile(
              value: '${summary.issuesOpen + summary.issuesInProgress}',
              label: 'Isu belum selesai',
              color: StatusColors.red,
              background: ClayColors.cardSurface,
              icon: Icons.report_problem_outlined,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const IssuesPage(standalone: true))),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _legend(),
        const SizedBox(height: 14),
        if (summary.lateTasks.isNotEmpty)
          PanelCard(
            title: 'Tugasan LEWAT (${summary.lateTasks.length})',
            action: TextButton(
                onPressed: () => openTasks(lateOnly: true),
                child: const Text('Lihat semua')),
            child: Column(
                children: summary.lateTasks
                    .take(8)
                    .map((x) => _taskRow(context, x))
                    .toList()),
          ),
        if (summary.dueSoon.isNotEmpty)
          PanelCard(
            title: 'Hampir tamat tempoh (24 jam)',
            child: Column(
                children: summary.dueSoon
                    .take(6)
                    .map((x) => _taskRow(context, x))
                    .toList()),
          ),
        if (showUnits && summary.byUnit.isNotEmpty)
          PanelCard(
            title: 'Kadar pematuhan mengikut jabatan',
            child: _ComplianceBars(
              rows: summary.byUnit
                  .map((u) => _BarRow(label: u.unitName, counts: u.counts))
                  .toList(),
            ),
          ),
        if (summary.directives.total > 0) _directives(summary.directives),
        if (summary.byOfficer
            .any((o) => o.counts.late > 0 || o.counts.pending > 0))
          PanelCard(
            title: 'Pegawai dengan tugasan tertunggak',
            child: Column(
              children: summary.byOfficer
                  .where((o) => o.counts.late > 0 || o.counts.pending > 0)
                  .take(10)
                  .map((o) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: CircleAvatar(
                          backgroundColor: o.counts.late > 0
                              ? StatusColors.redBg
                              : StatusColors.yellowBg,
                          child: Text(o.name.isEmpty ? '?' : o.name[0],
                              style: TextStyle(
                                  color: o.counts.late > 0
                                      ? StatusColors.red
                                      : StatusColors.yellow)),
                        ),
                        title: Text(o.name, style: ClayTypography.cardTitle),
                        subtitle:
                            Text(o.unitName, style: ClayTypography.bodySmall),
                        trailing: Text(
                          [
                            if (o.counts.late > 0) '${o.counts.late} lewat',
                            if (o.counts.pending > 0)
                              '${o.counts.pending} belum'
                          ].join(' • '),
                          style: ClayTypography.bodySmall.copyWith(
                              color: ClayColors.textPrimary,
                              fontWeight: FontWeight.w600),
                        ),
                      ))
                  .toList(),
            ),
          ),
        if (summary.topMissedSites.isNotEmpty)
          PanelCard(
            title: 'Lokasi paling kerap tidak dipantau',
            child: Column(
              children: summary.topMissedSites
                  .map((s) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: const Icon(Icons.place_outlined,
                            color: StatusColors.red),
                        title:
                            Text(s.siteName, style: ClayTypography.cardTitle),
                        trailing: Text(
                            '${s.missed} tidak dipantau${s.completedLate > 0 ? ' • ${s.completedLate} lewat' : ''}',
                            style: ClayTypography.bodySmall),
                      ))
                  .toList(),
            ),
          ),
        if (summary.openIssues.isNotEmpty)
          PanelCard(
            title: 'Isu penyelenggaraan belum selesai',
            action: TextButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const IssuesPage(standalone: true))),
              child: const Text('Lihat semua'),
            ),
            child: Column(
                children: summary.openIssues
                    .take(5)
                    .map((i) => IssueTile(
                        issue: i, onTap: () => showIssueSheet(context, i)))
                    .toList()),
          ),
        if (summary.byDay.length > 1)
          PanelCard(
            title: 'Kadar pematuhan harian',
            child: _DailyColumns(days: summary.byDay),
          ),
        PanelCard(
          child: Row(
            children: [
              const Icon(Icons.fact_check_outlined,
                  color: ClayColors.primaryAccent),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      '${summary.inspections} laporan pemeriksaan dihantar dalam tempoh ini.',
                      style: ClayTypography.body)),
            ],
          ),
        ),
        Text(
            'Dikemas kini ${formatTime(summary.generatedAt)} • dimuat semula setiap 5 minit',
            textAlign: TextAlign.center,
            style:
                ClayTypography.metadata.copyWith(color: ClayColors.textMuted)),
      ]),
    );
  }

  Widget _legend() {
    Widget item(Color c, IconData icon, String label, String desc) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Icon(icon, size: 14, color: c),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: c)),
              const SizedBox(width: 6),
              Expanded(child: Text(desc, style: ClayTypography.bodySmall)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: ClayColors.cardSurface.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(ClayRadius.card)),
      child: Column(
        children: [
          item(StatusColors.green, Icons.check_circle, 'HIJAU - SELESAI',
              'Pegawai telah melaksanakan tugasan.'),
          item(StatusColors.yellow, Icons.schedule, 'KUNING - BELUM SELESAI',
              'Masih dalam tempoh pelaksanaan.'),
          item(StatusColors.red, Icons.error, 'MERAH - LEWAT',
              'Gagal dilaksanakan dalam tempoh.'),
        ],
      ),
    );
  }

  Widget _taskRow(BuildContext context, TaskModel task) {
    return InkWell(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => TaskDetailPage(taskId: task.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(bucketIcon(task.bucket),
                size: 18, color: StatusColors.of(task.bucket)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title, style: ClayTypography.cardTitle),
                  Text(
                      '${task.assignedToName}${task.placeLabel.isNotEmpty ? ' • ${task.placeLabel}' : ''}',
                      style: ClayTypography.bodySmall,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
                task.isOverdue
                    ? formatDeadline(task.dueDate)
                    : formatTime(task.dueDate),
                style: ClayTypography.bodySmall
                    .copyWith(color: ClayColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _directives(ComplianceCounts d) {
    return PanelCard(
      title: 'Arahan Khas YDP',
      child: Row(
        children: [
          _miniStat('${d.total}', 'Jumlah'),
          _miniStat('${d.completed}', 'Selesai'),
          _miniStat('${d.pending}', 'Dalam tempoh'),
          _miniStat('${d.late}', 'Lewat'),
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: ClayColors.textPrimary)),
            Text(label, style: ClayTypography.bodySmall),
          ],
        ),
      );
}

class _BarRow {
  final String label;
  final ComplianceCounts counts;

  _BarRow({required this.label, required this.counts});
}

/// Horizontal bars: one measure (compliance %), one hue, value labelled directly.
class _ComplianceBars extends StatelessWidget {
  final List<_BarRow> rows;

  const _ComplianceBars({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: rows.map((r) {
        final rate = r.counts.complianceRate;
        return Tooltip(
          triggerMode: TooltipTriggerMode.tap,
          message:
              '${r.label}\nSelesai ikut jadual: ${r.counts.onTime}\nBelum selesai: ${r.counts.pending}\n'
              'Lewat: ${r.counts.late}\nSelesai lewat: ${r.counts.completedLate}\nJumlah: ${r.counts.total}',
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: Text(r.label,
                            style: ClayTypography.cardTitle,
                            overflow: TextOverflow.ellipsis)),
                    Text(rate == null ? '-' : '${rate.toStringAsFixed(1)}%',
                        style: ClayTypography.cardTitle
                            .copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      Container(
                          height: 10,
                          width: c.maxWidth,
                          decoration: BoxDecoration(
                              color: ClayColors.iconBackground,
                              borderRadius: BorderRadius.circular(4))),
                      Container(
                        height: 10,
                        width: c.maxWidth * ((rate ?? 0) / 100).clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                            color: ClayColors.primaryAccent,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                    '${r.counts.onTime}/${r.counts.total} ikut jadual • ${r.counts.late} lewat • ${r.counts.pending} dalam tempoh',
                    style: ClayTypography.metadata),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Columns of daily compliance % (single hue, tap a column for its counts).
class _DailyColumns extends StatelessWidget {
  final List<DayCompliance> days;

  const _DailyColumns({required this.days});

  @override
  Widget build(BuildContext context) {
    const height = 110.0;
    final shown = days.length > 31 ? days.sublist(days.length - 31) : days;
    return SizedBox(
      height: height + 34,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: shown.map((d) {
          final rate = d.counts.complianceRate ?? 0;
          final date = DateTime.tryParse(d.date);
          return Expanded(
            child: Tooltip(
              triggerMode: TooltipTriggerMode.tap,
              message:
                  '${date == null ? d.date : formatDateWithDay(date)}\nPematuhan: ${rate.toStringAsFixed(1)}%\n'
                  'Selesai ikut jadual: ${d.counts.onTime}/${d.counts.total}\nLewat: ${d.counts.late}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: (height * rate / 100).clamp(2.0, height),
                      decoration: const BoxDecoration(
                        color: ClayColors.primaryAccent,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 14,
                      child: shown.length <= 10 || shown.indexOf(d) % 5 == 0
                          ? FittedBox(
                              child: Text(
                                  date == null
                                      ? ''
                                      : '${date.day}/${date.month}',
                                  style: ClayTypography.metadata))
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Compliance ring and period summary shown on the gradient header.
class ComplianceHero extends StatelessWidget {
  final DashboardSummary summary;
  const ComplianceHero({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = summary.totals;
    final rate = t.complianceRate;
    final from = DateTime.tryParse(summary.from);
    final to = DateTime.tryParse(summary.to);
    final periodText = from == null || to == null
        ? ''
        : (from.day == 1 && from.month == to.month && from.year == to.year
            ? formatMonthYear(from)
            : '${formatDate(from)} - ${formatDate(to)}');
    // Light tints read on the dark glass; status meaning is repeated in the text.
    final ringColor = rate == null
        ? Colors.white54
        : (rate >= 85
            ? const Color(0xFF86EFAC)
            : (rate >= 60 ? const Color(0xFFFCD34D) : const Color(0xFFFCA5A5)));

    Widget mini(String value, String label, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CountUp(value,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: color,
                        height: 1.15)),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ClayColors.textOnDarkMuted)),
              ],
            ),
          ),
        );

    return Semantics(
      label:
          'Kadar pematuhan ${rate == null ? 'tiada data' : '${rate.toStringAsFixed(1)} peratus'}. ${t.onTime} daripada ${t.total} tugasan diselesaikan mengikut jadual.',
      excludeSemantics: true,
      child: GlassPanel(
        child: Row(
          children: [
            ProgressRing(
              value: (rate ?? 0) / 100,
              size: 100,
              stroke: 9,
              color: ringColor,
              track: Colors.white.withValues(alpha: 0.18),
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  rate == null
                      ? const Text('-',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white))
                      : CountUp(rate.toStringAsFixed(1),
                          decimals: 1,
                          suffix: '%',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.0)),
                  const SizedBox(height: 2),
                  const Text('pematuhan',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ClayColors.textOnDarkMuted)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ringkasan $periodText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          color: ClayColors.textOnDarkMuted,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(
                    t.total == 0
                        ? 'Tiada tugasan'
                        : '${t.onTime} / ${t.total} ikut jadual',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      mini('${t.pending}', 'Belum', const Color(0xFFFCD34D)),
                      const SizedBox(width: 6),
                      mini('${t.late}', 'Lewat', const Color(0xFFFCA5A5)),
                      const SizedBox(width: 6),
                      mini('${t.onTime + t.completedLate}', 'Selesai',
                          const Color(0xFF86EFAC)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
