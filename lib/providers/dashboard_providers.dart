// Dashboard Providers - Live stats for the Admin System Dashboard

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/attendance_service.dart';
import 'auth_provider.dart';

// All staff users (everyone except Admin)
final allStaffUsersProvider = FutureProvider<List<UserModel>>((ref) async {
  final authService = ref.watch(authServiceProvider);
  final allUsers = await authService.getAllUsers();
  return allUsers.where((u) => !u.isAdmin).toList();
});

// Today's attendance stats for the whole system
final dashboardTodayStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  final attendanceService = AttendanceService();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final records = await attendanceService.getAllAttendance(
    startDate: today,
    endDate: today,
  );

  final activeUsers = records
      .where((r) => r.isCheckedIn)
      .map((r) => r.userId)
      .toSet()
      .length;

  return {
    'recordsCount': records.length,
    'activeUsers': activeUsers,
  };
});
