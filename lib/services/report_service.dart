// Report Service - Aggregates attendance + task data for reports

import '../models/models.dart';
import 'attendance_service.dart';
import 'task_service.dart';

enum ReportPeriod { daily, weekly, monthly }

class OfficerAttendanceRow {
  final String name;
  final int daysPresent;
  final int checkIns;
  final int checkOuts;
  final int lateCount;
  final double totalHours;

  OfficerAttendanceRow({
    required this.name,
    required this.daysPresent,
    this.checkIns = 0,
    this.checkOuts = 0,
    this.lateCount = 0,
    required this.totalHours,
  });
}

class UnitAttendanceRow {
  final String unitId;
  final String unitName;
  final int officerCount;
  final int checkIns;
  final int checkOuts;
  final int lateCount;
  final double totalHours;

  UnitAttendanceRow({
    required this.unitId,
    required this.unitName,
    this.officerCount = 0,
    this.checkIns = 0,
    this.checkOuts = 0,
    this.lateCount = 0,
    required this.totalHours,
  });
}

class ReportData {
  final ReportPeriod period;
  final DateTime startDate;
  final DateTime endDate;

  // Attendance
  final int totalRecords;
  final int checkIns;
  final int checkOuts;
  final double totalHours;
  final int lateCount;
  final int uniqueOfficers;
  final List<OfficerAttendanceRow> officerRows;
  final List<UnitAttendanceRow> unitRows;

  // Tasks
  final int tasksAssigned;
  final int tasksCompleted;
  final int tasksPending;
  final int tasksInProgress;
  final int tasksOverdue;

  ReportData({
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.totalRecords,
    required this.checkIns,
    required this.checkOuts,
    required this.totalHours,
    required this.lateCount,
    required this.uniqueOfficers,
    required this.officerRows,
    required this.unitRows,
    required this.tasksAssigned,
    required this.tasksCompleted,
    required this.tasksPending,
    required this.tasksInProgress,
    required this.tasksOverdue,
  });

  String get periodLabel {
    switch (period) {
      case ReportPeriod.daily:
        return 'Harian';
      case ReportPeriod.weekly:
        return 'Mingguan';
      case ReportPeriod.monthly:
        return 'Bulanan';
    }
  }
}

class ReportService {
  final AttendanceService _attendanceService = AttendanceService();
  final TaskService _taskService = TaskService();

  // Compute the [start, end] date range for a period ending today.
  static (DateTime, DateTime) rangeFor(ReportPeriod period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case ReportPeriod.daily:
        return (today, today);
      case ReportPeriod.weekly:
        return (today.subtract(const Duration(days: 6)), today);
      case ReportPeriod.monthly:
        return (today.subtract(const Duration(days: 29)), today);
    }
  }

  Future<ReportData> generate({
    required UserModel user,
    required ReportPeriod period,
    String? unitId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (start, end) = startDate != null && endDate != null 
        ? (startDate, endDate)
        : rangeFor(period);

    // Attendance
    final attendance = unitId != null
        ? await _attendanceService.getUnitAttendance(unitId,
            startDate: start, endDate: end)
        : await _attendanceService.getAllAttendance(
            startDate: start, endDate: end);

    int checkIns = 0;
    int checkOuts = 0;
    int lateCount = 0;
    double totalHours = 0;
    final Map<String, OfficerAttendanceRow> rowByOfficer = {};
    final Map<String, UnitAttendanceRow> rowByUnit = {};
    final Set<String> uniqueOfficers = {};

    for (final r in attendance) {
      if (r.isCheckedIn) checkIns++;
      if (r.isCheckedOut) checkOuts++;
      if (r.isLate) lateCount++;
      final hours = r.totalHours ?? 0;
      totalHours += hours;
      uniqueOfficers.add(r.userId);

      // Per-officer aggregation
      final existingOfficer = rowByOfficer[r.userId];
      if (existingOfficer == null) {
        rowByOfficer[r.userId] = OfficerAttendanceRow(
          name: r.userName,
          daysPresent: 1,
          checkIns: r.isCheckedIn ? 1 : 0,
          checkOuts: r.isCheckedOut ? 1 : 0,
          lateCount: r.isLate ? 1 : 0,
          totalHours: hours,
        );
      } else {
        rowByOfficer[r.userId] = OfficerAttendanceRow(
          name: existingOfficer.name,
          daysPresent: existingOfficer.daysPresent + 1,
          checkIns: existingOfficer.checkIns + (r.isCheckedIn ? 1 : 0),
          checkOuts: existingOfficer.checkOuts + (r.isCheckedOut ? 1 : 0),
          lateCount: existingOfficer.lateCount + (r.isLate ? 1 : 0),
          totalHours: existingOfficer.totalHours + hours,
        );
      }

      // Per-unit aggregation
      final existingUnit = rowByUnit[r.unitId];
      if (existingUnit == null) {
        rowByUnit[r.unitId] = UnitAttendanceRow(
          unitId: r.unitId,
          unitName: r.unitId, // will be mapped to name in view
          officerCount: 1,
          checkIns: r.isCheckedIn ? 1 : 0,
          checkOuts: r.isCheckedOut ? 1 : 0,
          lateCount: r.isLate ? 1 : 0,
          totalHours: hours,
        );
      } else {
        rowByUnit[r.unitId] = UnitAttendanceRow(
          unitId: r.unitId,
          unitName: r.unitId,
          officerCount: existingUnit.officerCount + 1,
          checkIns: existingUnit.checkIns + (r.isCheckedIn ? 1 : 0),
          checkOuts: existingUnit.checkOuts + (r.isCheckedOut ? 1 : 0),
          lateCount: existingUnit.lateCount + (r.isLate ? 1 : 0),
          totalHours: existingUnit.totalHours + hours,
        );
      }
    }

    final officerRows = rowByOfficer.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final unitRows = rowByUnit.values.toList()
      ..sort((a, b) => a.unitId.compareTo(b.unitId));

    // Tasks
    List<TaskModel> tasks;
    if (unitId != null) {
      tasks = await _taskService.getUnitTasks(user, unitId);
    } else {
      tasks = await _taskService.getAllTasks(user);
    }

    bool inRange(DateTime d) {
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(start) && !day.isAfter(end);
    }

    int assigned = 0;
    int completed = 0;
    int pending = 0;
    int inProgress = 0;
    int overdue = 0;

    for (final t in tasks) {
      if (inRange(t.createdAt)) assigned++;
      switch (t.status) {
        case TaskStatus.completed:
          if (t.completedAt != null && inRange(t.completedAt!)) completed++;
          break;
        case TaskStatus.pending:
          pending++;
          break;
        case TaskStatus.inProgress:
          inProgress++;
          break;
        case TaskStatus.late:
        case TaskStatus.cancelled:
          break;
      }
      if (t.isOverdue) overdue++;
    }

    return ReportData(
      period: period,
      startDate: start,
      endDate: end,
      totalRecords: attendance.length,
      checkIns: checkIns,
      checkOuts: checkOuts,
      totalHours: totalHours,
      lateCount: lateCount,
      uniqueOfficers: uniqueOfficers.length,
      officerRows: officerRows,
      unitRows: unitRows,
      tasksAssigned: assigned,
      tasksCompleted: completed,
      tasksPending: pending,
      tasksInProgress: inProgress,
      tasksOverdue: overdue,
    );
  }
}
