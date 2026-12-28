// Contract tests: the fixtures are real responses from the Apps Script backend
// (regenerate with `node apps_script_tests/export_fixtures.js`).

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smarttracking_app/models/models.dart';

dynamic fixture(String name) => jsonDecode(File('test/fixtures/$name').readAsStringSync());

TaskModel task({
  TaskStatus status = TaskStatus.pending,
  DateTime? startAt,
  DateTime? dueDate,
  bool completedLate = false,
}) {
  final now = DateTime.now();
  return TaskModel(
    id: 't1',
    title: 'Pemeriksaan Tandas Awam',
    description: '',
    assignedBy: 'h1',
    assignedByName: 'Ketua',
    assignedTo: 'o1',
    assignedToName: 'Ahmad',
    unitId: 'u1',
    status: status,
    startAt: startAt,
    dueDate: dueDate,
    completedLate: completedLate,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('TaskModel status buckets (HIJAU / KUNING / MERAH)', () {
    final now = DateTime.now();

    test('open task inside its window is BELUM SELESAI', () {
      final t = task(startAt: now.subtract(const Duration(hours: 1)), dueDate: now.add(const Duration(hours: 3)));
      expect(t.bucket, MonitorBucket.pending);
      expect(t.statusDisplayName, 'BELUM SELESAI');
    });

    test('pending task past its deadline counts as LEWAT even before the server sweep', () {
      final t = task(startAt: now.subtract(const Duration(days: 1)), dueDate: now.subtract(const Duration(minutes: 1)));
      expect(t.bucket, MonitorBucket.late);
      expect(t.statusDisplayName, 'LEWAT');
    });

    test('future occurrence is AKAN DATANG and not started', () {
      final t = task(startAt: now.add(const Duration(days: 2)), dueDate: now.add(const Duration(days: 2, hours: 17)));
      expect(t.hasStarted, isFalse);
      expect(t.bucket, MonitorBucket.upcoming);
    });

    test('completed on time vs completed late', () {
      expect(task(status: TaskStatus.completed).bucket, MonitorBucket.onTime);
      expect(task(status: TaskStatus.completed).statusDisplayName, 'SELESAI');
      expect(task(status: TaskStatus.completed, completedLate: true).bucket, MonitorBucket.completedLate);
    });

    test('server LEWAT status and cancelled', () {
      expect(task(status: TaskStatus.late).bucket, MonitorBucket.late);
      expect(task(status: TaskStatus.late).isOpen, isTrue, reason: 'a late task can still be reported');
      expect(task(status: TaskStatus.cancelled).bucket, MonitorBucket.cancelled);
      expect(task(status: TaskStatus.cancelled).isOpen, isFalse);
    });

    test('isDueSoon only for open tasks close to the deadline', () {
      expect(task(startAt: now, dueDate: now.add(const Duration(hours: 1))).isDueSoon(), isTrue);
      expect(task(startAt: now, dueDate: now.add(const Duration(hours: 5))).isDueSoon(), isFalse);
      expect(task(status: TaskStatus.completed, dueDate: now.add(const Duration(minutes: 5))).isDueSoon(), isFalse);
    });
  });

  group('parsing real backend responses', () {
    test('login returns a user without password fields', () {
      final data = fixture('login.json') as Map<String, dynamic>;
      expect(data['token'], isA<String>());
      final user = UserModel.fromJson(Map<String, dynamic>.from(data['user']));
      expect(user.role, UserRole.officer);
      expect(user.name, 'Ahmad bin Ali');
      expect((data['user'] as Map).containsKey('passwordHash'), isFalse);
    });

    test('task list', () {
      final tasks = (fixture('tasks_list.json') as List).map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e))).toList();
      expect(tasks, isNotEmpty);
      final scheduled = tasks.firstWhere((t) => t.source == TaskSource.schedule);
      expect(scheduled.scheduleId, isNotNull);
      expect(scheduled.scheduledDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(scheduled.dueDate, isNotNull);
      expect(scheduled.requirePhoto, isTrue);
      expect(scheduled.minPhotos, 1);
      expect(scheduled.needsReport, isTrue);
      // 17:00 Malaysia time
      expect(scheduled.dueDate!.toUtc().hour, anyOf(9, 4, 8), reason: 'demo schedules are due 17:00, 12:00 or 16:30 MYT');
    });

    test('task detail with report, GPS and follow-up issue', () {
      final d = TaskDetail.fromJson(Map<String, dynamic>.from(fixture('task_detail.json')));
      expect(d.task.status, TaskStatus.completed);
      expect(d.task.completedLate, isFalse);
      expect(d.report, isNotNull);
      expect(d.report!.condition, SiteCondition.perluTindakan);
      expect(d.report!.photos.single, startsWith('https://drive.google.com/thumbnail?id='));
      expect(d.report!.withinRadius, isTrue);
      expect(d.report!.distanceMeters, lessThan(50));
      expect(d.report!.accuracy, 9);
      expect(d.issues.single.title, 'Paip sinki rosak');
      expect(d.issues.single.severity, IssueSeverity.high);
      expect(d.issues.single.status, IssueStatus.open);
      expect(d.task.progressUpdates.last.status, TaskStatus.completed);
    });

    test('late directive with reschedule history', () {
      final d = TaskDetail.fromJson(Map<String, dynamic>.from(fixture('task_detail_late.json')));
      expect(d.task.status, TaskStatus.late);
      expect(d.task.isDirective, isTrue);
      expect(d.changes.single.action, 'reschedule');
      expect(d.changes.single.actionLabel, 'Jadual semula');
      expect(d.changes.single.reason, 'Mesyuarat rasmi');
    });

    test('schedules show the frequency the way the proposal describes it', () {
      final schedules = (fixture('schedules.json') as List).map((e) => ScheduleModel.fromJson(Map<String, dynamic>.from(e))).toList();
      final toilet = schedules.firstWhere((s) => s.title == 'Pemeriksaan Tandas Awam');
      expect(toilet.frequency, ScheduleFrequency.weekly);
      expect(toilet.daysOfWeek, [1, 4]);
      expect(toilet.frequencyLabel, '2 kali seminggu (Isnin, Khamis), sebelum 17:00');
    });

    test('sites keep numeric coordinates', () {
      final sites = (fixture('sites.json') as List).map((e) => SiteModel.fromJson(Map<String, dynamic>.from(e))).toList();
      expect(sites.first.hasCoordinates, isTrue);
      expect(sites.first.latitude, closeTo(2.94, 0.01));
    });

    test('dashboard summary', () {
      final s = DashboardSummary.fromJson(Map<String, dynamic>.from(fixture('dashboard.json')));
      final t = s.totals;
      expect(t.total, t.onTime + t.completedLate + t.pending + t.late);
      expect(t.complianceRate, closeTo(t.onTime / t.total * 100, 0.1));
      expect(s.byUnit, isNotEmpty);
      expect(s.lateTasks.every((x) => x.status == TaskStatus.late), isTrue);
      expect(s.issuesOpen, 1);
      expect(s.openIssues.single.title, 'Paip sinki rosak');
      expect(s.directives.total, greaterThanOrEqualTo(1));
      expect(s.inspections, 1);
    });

    test('settings and notifications', () {
      final settings = SystemSettings.fromJson(Map<String, dynamic>.from(fixture('settings.json')));
      expect(settings.defaultDueTime, '17:00');
      expect(settings.reminderHoursBefore, 2);
      final notes = (fixture('notifications.json') as List).map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e))).toList();
      final lateNotes = notes.where((n) => n.type == NotificationType.taskLate).toList();
      expect(lateNotes, isNotEmpty);
      expect(lateNotes.every((n) => n.title == 'NOTIFIKASI KELEWATAN PEMANTAUAN'), isTrue);
      // A notice about one task opens it; a summary of many late tasks has nothing to open.
      for (final n in lateNotes) {
        expect(n.target, n.relatedId == null ? NotificationTarget.none : NotificationTarget.task);
      }
    });
  });

  group('lenient parsing of Sheet values', () {
    test('numbers and booleans stored as text', () {
      final t = TaskModel.fromJson({
        'id': 'x',
        'status': 'completed',
        'completedLate': 'TRUE',
        'minPhotos': '2',
        'requirePhoto': 'true',
        'dueDate': '2026-10-15T09:00:00.000Z',
      });
      expect(t.completedLate, isTrue);
      expect(t.minPhotos, 2);
      expect(t.requirePhoto, isTrue);
      expect(t.dueDate!.toUtc(), DateTime.utc(2026, 10, 15, 9));
    });

    test('empty cells become nulls / defaults', () {
      final s = SiteModel.fromJson({'id': 's', 'name': 'Pasar', 'latitude': '', 'longitude': null, 'radiusMeters': ''});
      expect(s.hasCoordinates, isFalse);
      expect(s.radiusMeters, 200);
    });
  });
}
