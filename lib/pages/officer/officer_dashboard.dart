// Officer Dashboard - Home screen for officers: today's monitoring tasks first,
// then attendance status.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../theme/clay_theme.dart';
import '../../providers/providers.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_list_card.dart';
import '../../widgets/epantau_widgets.dart';
import '../monitoring/issues_page.dart';
import '../monitoring/task_detail_page.dart';
import '../profile_page.dart';
import '../notifications_page.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/motion.dart';

class OfficerDashboard extends ConsumerWidget {
  const OfficerDashboard({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Selamat pagi';
    if (h < 14) return 'Selamat tengah hari';
    if (h < 19) return 'Selamat petang';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final attendanceState = ref.watch(attendanceProvider);
    final taskState = ref.watch(taskProvider);
    final notificationState = ref.watch(notificationProvider);

    final mine = taskState.assignedTasks;
    final today = DateTime.now();
    bool isToday(DateTime? d) => d != null && d.year == today.year && d.month == today.month && d.day == today.day;

    final open = mine.where((t) => t.isOpen && t.hasStarted).toList()
      ..sort((a, b) => (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100)));
    final late = open.where((t) => t.bucket == MonitorBucket.late).length;
    final pending = open.length - late;
    final doneToday = mine.where((t) => t.isCompleted && isToday(t.completedAt)).length;

    Future<void> refreshAll() async {
      await ref.read(attendanceProvider.notifier).refresh();
      await ref.read(taskProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
    }

    void openProfile() => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfilePage()));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: refreshAll,
        child: ListView(
          padding: const EdgeInsets.only(bottom: ClaySpacing.lg),
          children: [
            HeroHeader(
              eyebrow: '${_greeting()},',
              title: (user?.name ?? '').split(' ').first,
              subtitle: '${formatDateWithDay(today)} · ${user?.designation ?? user?.roleDisplayName ?? ''}',
              avatarText: initialsOf(user?.name),
              onAvatarTap: openProfile,
              actions: [
                ClayHeaderAction(icon: Icons.refresh, semanticLabel: 'Muat semula', onPressed: refreshAll),
                ClayHeaderAction(
                  icon: Icons.notifications_outlined,
                  semanticLabel: 'Notifikasi',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsPage())),
                  badge: notificationState.unreadCount > 0 ? CountBadge(notificationState.unreadCount) : null,
                ),
              ],
              overlap: _buildStatusCard(
                attendanceState.isCheckedIn,
                attendanceState.todayRecord,
                () => ref.read(shellNavigationIndexProvider.notifier).state = _attendanceTab,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(ClaySpacing.pagePadding, ClaySpacing.md, ClaySpacing.pagePadding, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: staggered(startIndex: 3, [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: KpiTile(value: '$pending', label: 'Belum selesai', color: StatusColors.yellow, background: StatusColors.yellowBg, icon: Icons.schedule)),
                        const SizedBox(width: 10),
                        Expanded(child: KpiTile(value: '$late', label: 'Lewat', color: StatusColors.red, background: StatusColors.redBg, icon: Icons.error)),
                        const SizedBox(width: 10),
                        Expanded(child: KpiTile(value: '$doneToday', label: 'Selesai hari ini', color: StatusColors.green, background: StatusColors.greenBg, icon: Icons.check_circle)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: ClaySpacing.md),
                    child: SectionLabel(
                      'Tugasan untuk dilaksanakan',
                      trailing: TextButton(
                        onPressed: () => ref.read(shellNavigationIndexProvider.notifier).state = _tasksTab,
                        child: const Text('Semua'),
                      ),
                    ),
                  ),
                  if (taskState.isLoading && mine.isEmpty)
                    const SkeletonList()
                  else if (open.isEmpty)
                    ClayCard(
                      child: Row(
                        children: [
                          const StatusIconTile(color: StatusColors.green, background: StatusColors.greenBg, icon: Icons.task_alt),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Tiada tugasan tertunggak. Syabas!', style: ClayTypography.body.copyWith(color: ClayColors.textPrimary))),
                        ],
                      ),
                    )
                  else
                    ...open.take(4).map((t) => TaskTile(
                          task: t,
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailPage(taskId: t.id)));
                            ref.read(taskProvider.notifier).refresh();
                          },
                        )),
                  const Padding(padding: EdgeInsets.only(top: ClaySpacing.sm), child: SectionLabel('Pintasan')),
                  ClayListCard(
                    icon: Icons.report_problem_outlined,
                    title: 'Isu susulan saya',
                    subtitle: 'Isu yang saya laporkan semasa pemantauan',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IssuesPage(standalone: true))),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tab indexes in OfficerShell.
  static const _attendanceTab = 1;
  static const _tasksTab = 3;

  /// Today's attendance at a glance; tapping opens the Kehadiran tab.
  Widget _buildStatusCard(bool isCheckedIn, AttendanceModel? todayRecord, VoidCallback onOpen) {
    final checkedOut = todayRecord?.isCheckedOut ?? false;
    final (Color color, Color bg, IconData icon, String title) = isCheckedIn
        ? (StatusColors.green, StatusColors.greenBg, Icons.verified_user_outlined, 'Sedang bertugas')
        : checkedOut
            ? (StatusColors.grey, StatusColors.greyBg, Icons.logout, 'Telah daftar keluar')
            : (StatusColors.yellow, StatusColors.yellowBg, Icons.fingerprint, 'Belum daftar masuk');

    final details = <String>[
      if (todayRecord?.checkIn != null) 'Masuk ${formatTime(todayRecord!.checkIn!.time)}',
      if (todayRecord?.duration != null) 'Tempoh ${formatDuration(todayRecord!.duration!)}',
    ];

    final needsAction = !isCheckedIn && !checkedOut;
    return ClayCard(
      onTap: onOpen,
      raised: true,
      margin: EdgeInsets.zero,
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      semanticLabel: 'Kehadiran hari ini: $title. Buka Kehadiran',
      child: Row(
        children: [
          PulseHalo(
            active: needsAction,
            color: const Color(0xFFF59E0B),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kehadiran hari ini', style: ClayTypography.metadata.copyWith(color: ClayColors.textMuted)),
                const SizedBox(height: 2),
                Text(title, style: ClayTypography.cardTitle.copyWith(color: needsAction ? ClayColors.textPrimary : color, fontWeight: FontWeight.w700)),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(details.join(' · '), style: ClayTypography.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (needsAction)
            ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: ClayColors.primaryAccent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Color(0x660369A1), blurRadius: 14, spreadRadius: -6, offset: Offset(0, 6))],
                ),
                child: const Text('Daftar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            )
          else ...[
            Text('Lihat', style: ClayTypography.body.copyWith(color: ClayColors.primaryAccent, fontWeight: FontWeight.w600)),
            const Icon(Icons.chevron_right, color: ClayColors.primaryAccent),
          ],
        ],
      ),
    );
  }
}
