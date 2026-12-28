// Officer Shell - Main navigation for officers

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/clay_bottom_nav.dart';
import '../../widgets/common_widgets.dart';
import '../../providers/notification_provider.dart';
import 'officer_dashboard.dart';
import 'check_in_page.dart';
import 'share_location_page.dart';
import 'my_history_page.dart';
import 'my_tasks_page.dart';

class OfficerShell extends ConsumerStatefulWidget {
  const OfficerShell({super.key});

  @override
  ConsumerState<OfficerShell> createState() => _OfficerShellState();
}

class _OfficerShellState extends ConsumerState<OfficerShell> {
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

  final _pages = const [
    OfficerDashboard(),
    CheckInPage(),
    ShareLocationPage(),
    MyTasksPage(),
    MyHistoryPage(),
  ];

  final _navItems = const [
    ClayNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Utama',
    ),
    ClayNavItem(
      icon: Icons.fingerprint_outlined,
      activeIcon: Icons.fingerprint_rounded,
      label: 'Kehadiran',
    ),
    ClayNavItem(
      icon: Icons.location_on_outlined,
      activeIcon: Icons.location_on_rounded,
      label: 'Lokasi',
    ),
    ClayNavItem(
      icon: Icons.assignment_outlined,
      activeIcon: Icons.assignment_rounded,
      label: 'Tugasan',
    ),
    ClayNavItem(
      icon: Icons.history_outlined,
      activeIcon: Icons.history_rounded,
      label: 'Sejarah',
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
