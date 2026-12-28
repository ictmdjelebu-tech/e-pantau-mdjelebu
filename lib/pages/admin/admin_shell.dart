// Admin Shell - Main navigation for Administrators

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/clay_bottom_nav.dart';
import '../../widgets/common_widgets.dart';
import 'system_dashboard.dart';
import 'manage_units_page.dart';
import 'manage_users_page.dart';
import 'system_reports_page.dart';
import 'system_settings_page.dart';
import 'admin_live_map_page.dart';
import '../monitoring/issues_page.dart';
import '../monitoring/manage_tasks_page.dart';
import '../monitoring/schedules_page.dart';
import '../more_page.dart';
import '../ydp/ydp_dashboard_page.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _currentIndex = 0;

  late final _pages = [
    SystemDashboard(
      onNavigate: (index) {
        setState(() => _currentIndex = index);
      },
    ),
    MorePage(title: 'e-PANTAU', items: [
      MoreItem(icon: Icons.dashboard_outlined, title: 'Dashboard Pemantauan (YDP)', builder: (_) => const YdpDashboardPage()),
      MoreItem(icon: Icons.assignment_outlined, title: 'Semua Tugasan', builder: (_) => const ManageTasksPage()),
      MoreItem(icon: Icons.event_repeat, title: 'Jadual & Lokasi Pemantauan', builder: (_) => const SchedulesPage()),
      MoreItem(icon: Icons.report_problem_outlined, title: 'Isu Susulan', builder: (_) => const IssuesPage()),
      MoreItem(icon: Icons.map_outlined, title: 'Peta Langsung Pegawai', builder: (_) => const AdminLiveMapPage()),
    ]),
    const ManageUnitsPage(),
    const ManageUsersPage(),
    // Bottom nav is capped at 5 tabs; reports and settings live under "Lagi".
    MorePage(items: [
      MoreItem(icon: Icons.insert_chart_outlined, title: 'Laporan Sistem', subtitle: 'Laporan kehadiran harian, mingguan dan bulanan', builder: (_) => const SystemReportsPage()),
      MoreItem(icon: Icons.settings_outlined, title: 'Tetapan Sistem', subtitle: 'Tetapan e-PANTAU, keselamatan dan kehadiran', builder: (_) => const SystemSettingsPage()),
    ]),
  ];

  final _navItems = const [
    ClayNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    ClayNavItem(
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
      label: 'e-PANTAU',
    ),
    ClayNavItem(
      icon: Icons.business_outlined,
      activeIcon: Icons.business_rounded,
      label: 'Jabatan',
    ),
    ClayNavItem(
      icon: Icons.people_outlined,
      activeIcon: Icons.people_rounded,
      label: 'Pengguna',
    ),
    ClayNavItem(
      icon: Icons.menu_outlined,
      activeIcon: Icons.menu_rounded,
      label: 'Lagi',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
        bottomNavigationBar: ClayBottomNav(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: _navItems,
        ),
      ),
    );
  }
}
