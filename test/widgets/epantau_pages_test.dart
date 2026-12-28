// Smoke tests: render the main e-PANTAU screens at phone size with real backend
// fixtures and fail on any exception (including RenderFlex overflow).

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smarttracking_app/models/models.dart';
import 'package:smarttracking_app/pages/auth/login_page.dart';
import 'package:smarttracking_app/pages/monitoring/directive_form_page.dart';
import 'package:smarttracking_app/pages/monitoring/manage_tasks_page.dart';
import 'package:smarttracking_app/pages/officer/inspection_page.dart';
import 'package:smarttracking_app/pages/monitoring/schedules_page.dart';
import 'package:smarttracking_app/pages/monitoring/task_detail_page.dart';
import 'package:smarttracking_app/pages/officer/my_tasks_page.dart';
import 'package:smarttracking_app/pages/ydp/ydp_dashboard_page.dart';
import 'package:smarttracking_app/providers/providers.dart';
import 'package:smarttracking_app/services/task_service.dart';
import 'package:smarttracking_app/theme/clay_theme.dart';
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

UserModel user(UserRole role, {String? unitId}) => UserModel(
      id: 'u-$role',
      email: 'x@mdj.gov.my',
      name: 'Pengguna Ujian Dengan Nama Yang Agak Panjang',
      role: role,
      unitId: unitId,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

// The vertical page list (pages also contain horizontal chip rows).
final pageScroll = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

void main() {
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

  Future<void> pump(WidgetTester tester, Widget page, UserModel u) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(u),
        allUnitsProvider.overrideWithValue(units),
        unreadCountProvider.overrideWithValue(3),
        dashboardSummaryProvider.overrideWith((ref) async => summary),
        taskDetailProvider.overrideWith((ref, id) async => id == lateDetail.task.id ? lateDetail : detail),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(tasks), u)),
        schedulesProvider.overrideWith((ref) async => schedules),
        sitesProvider.overrideWith((ref) async => sites),
      ],
      child: MaterialApp(theme: ClayTheme.theme, home: page),
    ));
    await tester.pumpAndSettle();
  }

  // Dispose pages that own timers before the test ends.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('YDP dashboard renders KPIs, legend and department chart', (tester) async {
    await pump(tester, const Scaffold(body: YdpDashboardPage()), user(UserRole.ydp));
    expect(find.text('Dashboard e-PANTAU MDJ'), findsOneWidget);
    expect(find.text('pematuhan'), findsOneWidget);
    expect(find.text('${summary.totals.total}'), findsWidgets);
    expect(find.text('HIJAU - SELESAI'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kadar pematuhan mengikut jabatan'), 300, scrollable: pageScroll);
    expect(find.text('Kadar pematuhan mengikut jabatan'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Isu penyelenggaraan belum selesai'), 300, scrollable: pageScroll);
    await unmount(tester);
  });

  testWidgets('task detail shows report, GPS check and issue', (tester) async {
    await pump(tester, TaskDetailPage(taskId: detail.task.id), user(UserRole.ydp));
    expect(find.text('SELESAI'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Laporan Pemeriksaan'), 300, scrollable: pageScroll);
    expect(find.textContaining('Di lokasi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Paip sinki rosak'), 300, scrollable: pageScroll);
    expect(find.text('Paip sinki rosak'), findsOneWidget);
  });

  testWidgets('late task shows manager actions for the head of department', (tester) async {
    await pump(tester, TaskDetailPage(taskId: lateDetail.task.id), user(UserRole.headOfUnit, unitId: lateDetail.task.unitId));
    expect(find.text('LEWAT'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Tukar Pegawai'), 300, scrollable: pageScroll);
    expect(find.text('Jadual Semula'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);
  });

  testWidgets('assignee sees MULA PEMANTAUAN on an open task', (tester) async {
    final officer = user(UserRole.officer, unitId: lateDetail.task.unitId);
    final mine = TaskDetail(
      task: TaskModel.fromJson({...lateDetail.task.toJson(), 'assignedTo': officer.id, 'requirePhoto': true}),
    );
    await tester.binding.setSurfaceSize(null);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(officer),
        taskDetailProvider.overrideWith((ref, id) async => mine),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(tasks), officer)),
      ],
      child: MaterialApp(theme: ClayTheme.theme, home: TaskDetailPage(taskId: mine.task.id)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('MULA PEMANTAUAN'), findsOneWidget);
    expect(find.text('Tukar Pegawai'), findsNothing);
  });

  testWidgets('officer task list tabs', (tester) async {
    final officer = user(UserRole.officer);
    final mine = tasks.map((t) => TaskModel.fromJson({...t.toJson(), 'assignedTo': officer.id})).toList();
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(officer),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(mine), officer)),
      ],
      child: MaterialApp(theme: ClayTheme.theme, home: const MyTasksPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hari Ini'), findsOneWidget);
    await tester.tap(find.textContaining('Akan Datang'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Selesai ('));
    await tester.pumpAndSettle();
  });

  testWidgets('manager task list with filters', (tester) async {
    await pump(tester, const ManageTasksPage(), user(UserRole.ydp));
    expect(find.text('Arahan Khas'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'LEWAT'));
    await tester.pumpAndSettle();
  });

  testWidgets('schedules and sites tabs', (tester) async {
    await pump(tester, const SchedulesPage(), user(UserRole.headOfUnit, unitId: units.first.id));
    expect(find.text('Pemeriksaan Tandas Awam'), findsOneWidget);
    expect(find.text('2 kali seminggu (Isnin, Khamis), sebelum 17:00'), findsOneWidget);
    await tester.tap(find.text('Lokasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tandas Awam Kuala Klawang'), findsOneWidget);
  });

  testWidgets('schedule form opens for editing', (tester) async {
    await pump(tester, ScheduleFormPage(schedule: schedules.first), user(UserRole.headOfUnit, unitId: units.first.id));
    expect(find.text('Kemas Kini Jadual'), findsOneWidget);
    expect(find.text('SIMPAN JADUAL'), findsOneWidget);
  });

  testWidgets('inspection flow: steps, condition choice and problem toggle', (tester) async {
    final officer = user(UserRole.officer);
    final t = TaskModel.fromJson({...tasks.firstWhere((x) => x.requirePhoto).toJson(), 'assignedTo': officer.id});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(officer),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(tasks), officer)),
      ],
      child: MaterialApp(theme: ClayTheme.theme, home: InspectionPage(task: t)),
    ));
    // GPS never resolves without the platform plugin, so the spinner keeps animating: pump frames manually.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('HANTAR LAPORAN'), findsOneWidget);
    expect(find.textContaining('Gambar keadaan lokasi'), findsOneWidget);
    // GPS is unavailable in tests, so the page shows the error instead of crashing.
    expect(find.text('Kesan semula'), findsOneWidget);
    await tester.dragUntilVisible(find.text('Perlu Tindakan'), pageScroll, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Perlu Tindakan'));
    await tester.pump(const Duration(milliseconds: 300));
    // Choosing "Perlu Tindakan" opens the follow-up issue editor automatically.
    await tester.dragUntilVisible(find.text('Masalah 1'), pageScroll, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Masalah 1'), findsOneWidget);
    // Submitting without GPS / photos is blocked with a clear message.
    await tester.tap(find.text('HANTAR LAPORAN'));
    await tester.pump();
    expect(find.textContaining('Lokasi GPS belum dikesan'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('login page', (tester) async {
    await pump(tester, const LoginPage(), user(UserRole.officer));
    expect(find.text('e-PANTAU MDJ'), findsOneWidget);
    expect(find.text('Pantau • Lapor • Tindakan'), findsOneWidget);
    expect(find.text('Log Masuk'), findsOneWidget);
    expect(find.text('Tetapan pelayan'), findsOneWidget);
  });

  testWidgets('YDP directive form', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ydp = user(UserRole.ydp);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(ydp),
        allUnitsProvider.overrideWithValue(units),
        sitesProvider.overrideWith((ref) async => sites),
        assignablePeopleProvider.overrideWith((ref) async => [user(UserRole.officer, unitId: units.first.id)]),
        taskProvider.overrideWith((ref) => TaskNotifier(FakeTaskService(tasks), ydp)),
      ],
      child: MaterialApp(theme: ClayTheme.theme, home: const DirectiveFormPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Arahan Khas YDP'), findsOneWidget);
    expect(find.text('3 hari'), findsOneWidget);
    expect(find.text('HANTAR ARAHAN'), findsOneWidget);
  });
}
