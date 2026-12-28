// Visual review harness (not part of the normal `flutter test` run).
// Renders key screens with real fonts at phone size and writes PNGs:
//   flutter test test_screens/screens_test.dart --update-goldens
// Output: test_screens/out/*.png

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smarttracking_app/models/models.dart';
import 'package:smarttracking_app/pages/auth/login_page.dart';
import 'package:smarttracking_app/pages/monitoring/directive_form_page.dart';
import 'package:smarttracking_app/pages/monitoring/manage_tasks_page.dart';
import 'package:smarttracking_app/pages/monitoring/task_detail_page.dart';
import 'package:smarttracking_app/pages/monitoring/schedules_page.dart';
import 'package:smarttracking_app/pages/officer/officer_dashboard.dart';
import 'package:smarttracking_app/pages/officer/my_tasks_page.dart';
import 'package:smarttracking_app/pages/officer/inspection_page.dart';
import 'package:smarttracking_app/pages/ydp/ydp_dashboard_page.dart';
import 'package:smarttracking_app/pages/more_page.dart';
import 'package:smarttracking_app/providers/providers.dart';
import 'package:smarttracking_app/services/attendance_service.dart';
import 'package:smarttracking_app/services/notification_service.dart';
import 'package:smarttracking_app/services/task_service.dart';
import 'package:smarttracking_app/pages/admin/system_dashboard.dart';
import 'package:smarttracking_app/pages/admin/system_reports_page.dart';
import 'package:smarttracking_app/pages/admin/manage_units_page.dart';
import 'package:smarttracking_app/pages/admin/manage_users_page.dart';
import 'package:smarttracking_app/pages/admin/system_settings_page.dart';
import 'package:smarttracking_app/pages/head_of_unit/unit_dashboard.dart';
import 'package:smarttracking_app/pages/head_of_unit/unit_attendance_page.dart';
import 'package:smarttracking_app/services/unit_service.dart';
import 'package:smarttracking_app/theme/clay_theme.dart';
import 'package:smarttracking_app/widgets/clay_bottom_nav.dart';
import 'package:smarttracking_app/widgets/motion.dart';

dynamic fixture(String name) => jsonDecode(File('test/fixtures/$name').readAsStringSync());

class FakeTaskService extends TaskService {
  final List<TaskModel> tasks;
  FakeTaskService(this.tasks);
  @override
  Future<List<TaskModel>> listTasks({
    String? assignedTo,
    String? assignedBy,
    String? unitId,
    String? siteId,
    TaskSource? source,
    List<TaskStatus>? statuses,
    DateTime? from,
    DateTime? to,
    bool openOnly = false,
    int limit = 500,
  }) async =>
      tasks;
}


class FakeUnitNotifier extends UnitNotifier {
  FakeUnitNotifier(UnitState s) : super(UnitService(), null) {
    state = s;
  }
}

UserModel user(UserRole role, {String? unitId}) => UserModel(
      id: 'u-$role',
      email: 'aminah@mdj.gov.my',
      name: 'Aminah binti Yusof',
      role: role,
      unitId: unitId,
      designation: 'Pembantu Kesihatan Awam',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

Future<void> loadFonts() async {
  const dir = 'C:/flutter/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async => ByteData.view(File('$dir/$n').readAsBytesSync().buffer);
  // Register Roboto under the test default family too, so styles without a family render real glyphs.
  for (final family in ['Roboto', 'FlutterTest', 'Ahem']) {
    final loader = FontLoader(family)
      ..addFont(f('roboto-regular.ttf'))
      ..addFont(f('roboto-medium.ttf'))
      ..addFont(f('roboto-bold.ttf'))
      ..addFont(f('roboto-black.ttf'));
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')..addFont(f('materialicons-regular.otf'));
  await icons.load();
}

void main() {
  setUpAll(loadFonts);
  Motion.ambient = false; // looping decor would stop pumpAndSettle from finishing

  final tasks = (fixture('tasks_list.json') as List).map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e))).toList();
  final summary = DashboardSummary.fromJson(Map<String, dynamic>.from(fixture('dashboard.json')));
  final detail = TaskDetail.fromJson(Map<String, dynamic>.from(fixture('task_detail.json')));
  final lateDetail = TaskDetail.fromJson(Map<String, dynamic>.from(fixture('task_detail_late.json')));
  final schedules = (fixture('schedules.json') as List).map((e) => ScheduleModel.fromJson(Map<String, dynamic>.from(e))).toList();
  final sites = (fixture('sites.json') as List).map((e) => SiteModel.fromJson(Map<String, dynamic>.from(e))).toList();
  final units = [
    UnitModel(id: summary.byUnit.first.unitId, name: summary.byUnit.first.unitName, code: 'JKP', createdAt: DateTime(2026), updatedAt: DateTime(2026)),
  ];

  Future<void> shot(WidgetTester tester, String name, Widget page, UserModel u, {double height = 844, bool settle = true, List<Override> extra = const []}) async {
    tester.view.physicalSize = Size(390 * 2, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(u),
        allUnitsProvider.overrideWithValue(units),
        unreadCountProvider.overrideWithValue(3),
        dashboardSummaryProvider.overrideWith((ref) async => summary),
        taskDetailProvider.overrideWith((ref, id) async => id == lateDetail.task.id ? lateDetail : detail),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(tasks.map((t) => TaskModel.fromJson({...t.toJson(), 'assignedTo': u.id})).toList()), u)),
        schedulesProvider.overrideWith((ref) async => schedules),
        sitesProvider.overrideWith((ref) async => sites),
        attendanceProvider.overrideWith((ref) => AttendanceNotifier(AttendanceService(), null)),
        notificationProvider.overrideWith((ref) => NotificationNotifier(NotificationService(), null)),
        ...extra,
      ],
      child: MaterialApp(debugShowCheckedModeBanner: false, theme: ClayTheme.theme.copyWith(platform: TargetPlatform.android), home: page),
    ));
    if (settle) { await tester.pumpAndSettle(); } else { await tester.pump(const Duration(milliseconds: 500)); }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
    await tester.pumpWidget(const SizedBox());
  }

  Widget withNav(Widget body, List<ClayNavItem> items) => Scaffold(
        body: body,
        bottomNavigationBar: ClayBottomNav(currentIndex: 0, onTap: (_) {}, items: items),
      );

  const officerNav = [
    ClayNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Utama'),
    ClayNavItem(icon: Icons.fingerprint_outlined, activeIcon: Icons.fingerprint_rounded, label: 'Kehadiran'),
    ClayNavItem(icon: Icons.location_on_outlined, activeIcon: Icons.location_on_rounded, label: 'Lokasi'),
    ClayNavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Tugasan'),
    ClayNavItem(icon: Icons.history_outlined, activeIcon: Icons.history_rounded, label: 'Sejarah'),
  ];
  const ydpNav = [
    ClayNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    ClayNavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Tugasan'),
    ClayNavItem(icon: Icons.report_problem_outlined, activeIcon: Icons.report_problem_rounded, label: 'Isu'),
    ClayNavItem(icon: Icons.menu_outlined, activeIcon: Icons.menu_rounded, label: 'Lagi'),
  ];

  testWidgets('01 login', (t) => shot(t, '01_login', const LoginPage(), user(UserRole.officer)));
  testWidgets('02 officer dashboard', (t) => shot(t, '02_officer_dashboard', withNav(const OfficerDashboard(), officerNav), user(UserRole.officer, unitId: units.first.id), height: 1100));
  testWidgets('03 my tasks', (t) => shot(t, '03_my_tasks', const MyTasksPage(), user(UserRole.officer, unitId: units.first.id)));
  testWidgets('04 task detail', (t) => shot(t, '04_task_detail', TaskDetailPage(taskId: detail.task.id), user(UserRole.ydp), height: 1500));
  testWidgets('05 task detail late', (t) => shot(t, '05_task_detail_late', TaskDetailPage(taskId: lateDetail.task.id), user(UserRole.headOfUnit, unitId: lateDetail.task.unitId), height: 1300));
  testWidgets('06 ydp dashboard', (t) => shot(t, '06_ydp_dashboard', withNav(const YdpDashboardPage(), ydpNav), user(UserRole.ydp), height: 1700));
  testWidgets('07 manage tasks', (t) => shot(t, '07_manage_tasks', const ManageTasksPage(), user(UserRole.ydp)));
  testWidgets('08 schedules', (t) => shot(t, '08_schedules', const SchedulesPage(), user(UserRole.headOfUnit, unitId: units.first.id)));
  testWidgets('09 inspection', (t) => shot(t, '09_inspection', InspectionPage(task: TaskModel.fromJson({...tasks.first.toJson(), 'requirePhoto': true})), user(UserRole.officer), height: 1400, settle: false));
  testWidgets('10 directive form', (t) => shot(t, '10_directive', const DirectiveFormPage(), user(UserRole.ydp)));
  testWidgets('11 more', (t) => shot(
        t,
        '11_more',
        MorePage(items: [
          MoreItem(icon: Icons.event_repeat, title: 'Jadual & Lokasi Pemantauan', builder: (_) => const SizedBox()),
          MoreItem(icon: Icons.map_outlined, title: 'Peta Langsung Pegawai', builder: (_) => const SizedBox()),
        ]),
        user(UserRole.ydp),
      ));

  // ---- Admin & head of unit ----
  UserModel staff(String id, String name, String designation) => UserModel(
        id: id, email: '$id@mdj.gov.my', name: name, role: UserRole.officer, unitId: units.first.id,
        designation: designation, createdAt: DateTime(2026), updatedAt: DateTime(2026));
  final officers = [
    staff('o1', 'Ahmad bin Ali', 'Pembantu Kesihatan Awam'),
    staff('o2', 'Siti binti Hassan', 'Penolong Pegawai Kesihatan'),
    staff('o3', 'Rahim bin Osman', 'Pekerja Awam'),
  ];
  final now = DateTime.now();
  AttendanceModel att(String uid, {bool out = false}) => AttendanceModel(
        id: 'a-$uid', userId: uid, userName: uid, unitId: units.first.id, date: 'x',
        checkIn: GeoCheckIn(time: now.subtract(const Duration(hours: 3)), latitude: 2.94, longitude: 102.07, address: 'Pejabat MDJ, Kuala Klawang'),
        checkOut: out ? GeoCheckIn(time: now, latitude: 2.94, longitude: 102.07, address: 'Pejabat MDJ') : null,
        createdAt: now, updatedAt: now);
  final unitState = UnitState(units: units, selectedUnit: units.first, unitOfficers: officers);
  final staffOverrides = <Override>[
    unitProvider.overrideWith((ref) => FakeUnitNotifier(unitState)),
    allStaffUsersProvider.overrideWith((ref) async => officers),
    dashboardTodayStatsProvider.overrideWith((ref) async => {'activeUsers': 2, 'recordsCount': 2}),
    unitTodayAttendanceProvider.overrideWith((ref) async => {'o1': att('o1'), 'o2': att('o2', out: true)}),
  ];
  const adminNav = [
    ClayNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    ClayNavItem(icon: Icons.fact_check_outlined, activeIcon: Icons.fact_check_rounded, label: 'e-PANTAU'),
    ClayNavItem(icon: Icons.business_outlined, activeIcon: Icons.business_rounded, label: 'Jabatan'),
    ClayNavItem(icon: Icons.people_outlined, activeIcon: Icons.people_rounded, label: 'Pengguna'),
    ClayNavItem(icon: Icons.menu_outlined, activeIcon: Icons.menu_rounded, label: 'Lagi'),
  ];
  const houNav = [
    ClayNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Dashboard'),
    ClayNavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: 'Tugasan'),
    ClayNavItem(icon: Icons.event_repeat_outlined, activeIcon: Icons.event_repeat_rounded, label: 'Jadual'),
    ClayNavItem(icon: Icons.report_problem_outlined, activeIcon: Icons.report_problem_rounded, label: 'Isu'),
    ClayNavItem(icon: Icons.menu_outlined, activeIcon: Icons.menu_rounded, label: 'Lagi'),
  ];
  final admin = user(UserRole.admin);
  final hou = user(UserRole.headOfUnit, unitId: units.first.id);

  testWidgets('20 admin dashboard', (t) => shot(t, '20_admin_dashboard', withNav(SystemDashboard(onNavigate: (_) {}), adminNav), admin, height: 1100, extra: staffOverrides));
  testWidgets('21 manage units', (t) => shot(t, '21_manage_units', const ManageUnitsPage(), admin, extra: staffOverrides, settle: false));
  testWidgets('22 manage users', (t) => shot(t, '22_manage_users', const ManageUsersPage(), admin, extra: staffOverrides, settle: false));
  testWidgets('23 system reports', (t) => shot(t, '23_system_reports', const SystemReportsPage(), admin, extra: staffOverrides));
  testWidgets('24 system settings', (t) => shot(t, '24_system_settings', const SystemSettingsPage(), admin, height: 1400, extra: staffOverrides, settle: false));
  testWidgets('30 hou dashboard', (t) => shot(t, '30_hou_dashboard', withNav(const UnitDashboard(), houNav), hou, height: 1500, extra: staffOverrides));
  testWidgets('31 hou attendance', (t) => shot(t, '31_hou_attendance', const UnitAttendancePage(), hou, extra: staffOverrides, settle: false));
}
