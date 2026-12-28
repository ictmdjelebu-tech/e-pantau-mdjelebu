// System Dashboard - Admin overview of entire system

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../providers/providers.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/clay_list_card.dart';
import '../../widgets/clay_metric_card.dart';
import '../../widgets/motion.dart';
import '../../widgets/epantau_widgets.dart' show SectionLabel;
import '../notifications_page.dart';
import '../profile_page.dart';
import 'system_reports_page.dart';
import 'system_settings_page.dart';

class SystemDashboard extends ConsumerWidget {
  /// Switches the AdminShell tab (2 = Jabatan, 3 = Pengguna).
  final Function(int) onNavigate;

  const SystemDashboard({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final unitState = ref.watch(unitProvider);
    final totalUsers = ref.watch(allStaffUsersProvider).valueOrNull?.length;
    final stats = ref.watch(dashboardTodayStatsProvider).valueOrNull;
    final unread = ref.watch(unreadCountProvider);

    String show(int? v) => v == null ? '–' : '$v';

    Future<void> refresh() async {
      await ref.read(unitProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
      ref.invalidate(allStaffUsersProvider);
      ref.invalidate(dashboardTodayStatsProvider);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: ClaySpacing.lg),
          children: [
            HeroHeader(
              eyebrow: 'Pentadbir Sistem',
              title: 'Dashboard Sistem',
              subtitle: 'Ringkasan hari ini · ${formatDateWithDay(DateTime.now())}',
              avatarText: initialsOf(user?.name ?? 'Pentadbir'),
              onAvatarTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
              actions: [
                ClayHeaderAction(icon: Icons.refresh, semanticLabel: 'Muat semula', onPressed: refresh),
                ClayHeaderAction(
                  icon: Icons.notifications_outlined,
                  semanticLabel: 'Notifikasi',
                  badge: unread > 0 ? CountBadge(unread) : null,
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage())),
                ),
              ],
              hang: 70,
              overlap: GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.25,
                children: [
                  ClayMetricCard(value: '${unitState.units.length}', label: 'Jabatan', icon: Icons.apartment, onTap: () => onNavigate(2)),
                  ClayMetricCard(value: show(totalUsers), label: 'Pengguna', icon: Icons.people_outline, onTap: () => onNavigate(3)),
                  ClayMetricCard(value: show(stats?['activeUsers']), label: 'Aktif hari ini', icon: Icons.how_to_reg_outlined, accentColor: ClayColors.success),
                  ClayMetricCard(value: show(stats?['recordsCount']), label: 'Rekod kehadiran', icon: Icons.fact_check_outlined, accentColor: ClayColors.secondaryAccent),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(ClaySpacing.pagePadding, ClaySpacing.md, ClaySpacing.pagePadding, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: staggered(startIndex: 3, [
                  const SectionLabel('Pengurusan sistem'),
                  ..._actions(context).expand((w) => [w, const SizedBox(height: 10)]),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context) => [
        ClayListCard(
          icon: Icons.apartment,
          title: 'Urus Jabatan',
          subtitle: 'Tambah, kemas kini atau nyahaktif jabatan',
          onTap: () => onNavigate(2),
        ),
        ClayListCard(
          icon: Icons.manage_accounts_outlined,
          title: 'Urus Pengguna',
          subtitle: 'Akaun pegawai, Ketua Jabatan dan YDP',
          onTap: () => onNavigate(3),
        ),
        ClayListCard(
          icon: Icons.insert_chart_outlined,
          title: 'Laporan Sistem',
          subtitle: 'Laporan kehadiran seluruh MDJ',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SystemReportsPage())),
        ),
        ClayListCard(
          icon: Icons.settings_outlined,
          title: 'Tetapan Sistem',
          subtitle: 'Tetapan e-PANTAU, keselamatan dan kehadiran',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SystemSettingsPage())),
        ),
      ];
}
