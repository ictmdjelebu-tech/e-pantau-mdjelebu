// Head of Unit Shell - Ketua Jabatan: department dashboard, tasks, schedules, issues.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/clay_bottom_nav.dart';
import '../../widgets/common_widgets.dart';
import '../../providers/notification_provider.dart';
import '../monitoring/issues_page.dart';
import '../monitoring/manage_tasks_page.dart';
import '../monitoring/schedules_page.dart';
import '../more_page.dart';
import '../officer/check_in_page.dart';
import '../officer/my_tasks_page.dart';
import '../ydp/ydp_dashboard_page.dart';
import 'live_map_page.dart';
import 'unit_attendance_page.dart';
import 'unit_dashboard.dart';
import 'unit_reports_page.dart';

class HeadOfUnitShell extends ConsumerStatefulWidget {
  const HeadOfUnitShell({super.key});

  @override
  ConsumerState<HeadOfUnitShell> createState() => _HeadOfUnitShellState();
}

class _HeadOfUnitShellState extends ConsumerState<HeadOfUnitShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listenManual(shellNavigationIndexProvider, (prev, next) {
        if (next >= 0 && next < _pages.length) {
          setState(() => _currentIndex = next);
          ref.read(shellNavigationIndexProvider.notifier).state = -1;
        }
      });
    });
  }

  final _pages = [
    const YdpDashboardPage(),
    const ManageTasksPage(),
    const SchedulesPage(),
    const IssuesPage(),
    MorePage(items: [
      MoreItem(icon: Icons.groups_outlined, title: 'Pasukan Saya', subtitle: 'Status pegawai hari ini', builder: (_) => const UnitDashboard()),
      MoreItem(icon: Icons.assignment_ind_outlined, title: 'Tugasan Saya', subtitle: 'Tugasan yang diberikan kepada anda', builder: (_) => const MyTasksPage()),
      MoreItem(icon: Icons.map_outlined, title: 'Peta Langsung', builder: (_) => const LiveMapPage()),
      MoreItem(icon: Icons.fingerprint, title: 'Kehadiran Jabatan', builder: (_) => const UnitAttendancePage()),
      MoreItem(icon: Icons.insert_chart_outlined, title: 'Laporan Kehadiran', builder: (_) => const UnitReportsPage()),
      MoreItem(icon: Icons.login, title: 'Daftar Masuk / Keluar', builder: (_) => const CheckInPage()),
    ]),
  ];

  final _navItems = const [
    ClayNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    ClayNavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Tugasan'),
    ClayNavItem(icon: Icons.event_repeat_outlined, activeIcon: Icons.event_repeat_rounded, label: 'Jadual'),
    ClayNavItem(icon: Icons.report_problem_outlined, activeIcon: Icons.report_problem_rounded, label: 'Isu'),
    ClayNavItem(icon: Icons.menu_outlined, activeIcon: Icons.menu_rounded, label: 'Lagi'),
  ];

  @override
  Widget build(BuildContext context) {
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(index: _currentIndex, children: _pages),
        bottomNavigationBar: ClayBottomNav(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: _navItems,
        ),
      ),
    );
  }
}
