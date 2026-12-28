// YDP Shell - Yang Dipertua's view: dashboard first, then tasks, issues and more.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/clay_bottom_nav.dart';
import '../../widgets/common_widgets.dart';
import '../admin/admin_live_map_page.dart';
import '../admin/system_reports_page.dart';
import '../monitoring/issues_page.dart';
import '../monitoring/manage_tasks_page.dart';
import '../monitoring/schedules_page.dart';
import '../more_page.dart';
import 'ydp_dashboard_page.dart';

class YdpShell extends ConsumerStatefulWidget {
  const YdpShell({super.key});

  @override
  ConsumerState<YdpShell> createState() => _YdpShellState();
}

class _YdpShellState extends ConsumerState<YdpShell> {
  int _currentIndex = 0;

  final _pages = [
    const YdpDashboardPage(),
    const ManageTasksPage(),
    const IssuesPage(),
    MorePage(items: [
      MoreItem(icon: Icons.event_repeat, title: 'Jadual & Lokasi Pemantauan', builder: (_) => const SchedulesPage()),
      MoreItem(icon: Icons.map_outlined, title: 'Peta Langsung Pegawai', builder: (_) => const AdminLiveMapPage()),
      MoreItem(icon: Icons.insert_chart_outlined, title: 'Laporan Kehadiran', builder: (_) => const SystemReportsPage()),
    ]),
  ];

  final _navItems = const [
    ClayNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    ClayNavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Tugasan'),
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
