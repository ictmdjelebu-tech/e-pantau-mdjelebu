// Attendance Service - check-in / check-out records via the e-PANTAU API

import '../models/models.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

class AttendanceService {
  final ApiClient _api;

  AttendanceService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  AttendanceModel? _one(dynamic data) =>
      data == null ? null : AttendanceModel.fromJson(Map<String, dynamic>.from(data));

  // Today's record for the signed-in user
  Future<AttendanceModel?> getTodayRecord(String userId, String date) async {
    return _one(await _api.call('attendance.today', {'date': date}));
  }

  // Signed-in user's attendance history
  Future<List<AttendanceModel>> getUserAttendance(String userId, {int limit = 100}) async {
    return mapList(await _api.call('attendance.history', {'limit': limit}), AttendanceModel.fromJson);
  }

  // All attendance records in a date range (admin / YDP reports)
  Future<List<AttendanceModel>> getAllAttendance({DateTime? startDate, DateTime? endDate}) async {
    return mapList(
      await _api.call('attendance.list', {
        if (startDate != null) 'from': ymd(startDate),
        if (endDate != null) 'to': ymd(endDate),
      }),
      AttendanceModel.fromJson,
    );
  }

  Future<List<AttendanceModel>> getUnitAttendance(
    String unitId, {
    DateTime? startDate,
    DateTime? endDate,
    int limit = 500,
  }) async {
    final rows = mapList(
      await _api.call('attendance.list', {
        'unitId': unitId,
        if (startDate != null) 'from': ymd(startDate),
        if (endDate != null) 'to': ymd(endDate),
      }),
      AttendanceModel.fromJson,
    );
    return rows.take(limit).toList();
  }

  // Today's currently-working officers for a unit
  Future<Map<String, AttendanceModel>> getUnitTodayWorkingOfficers(String unitId, String date) async {
    final rows = mapList(await _api.call('attendance.list', {'unitId': unitId, 'date': date}), AttendanceModel.fromJson);
    return {for (final r in rows.where((r) => r.isCurrentlyWorking)) r.userId: r};
  }

  Future<AttendanceModel> checkIn({
    required String userId,
    required String unitId,
    required double latitude,
    required double longitude,
    required String address,
    bool isMocked = false,
    String? photoUrl,
    String? notes,
  }) async {
    return _one(await _api.call('attendance.checkIn', {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'isMocked': isMocked,
      'photoUrl': photoUrl,
      'notes': notes,
    }))!;
  }

  Future<AttendanceModel> checkOut({
    required String userId,
    required double latitude,
    required double longitude,
    required String address,
    bool isMocked = false,
    String? photoUrl,
    String? notes,
  }) async {
    return _one(await _api.call('attendance.checkOut', {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'isMocked': isMocked,
      'photoUrl': photoUrl,
      'notes': notes,
    }))!;
  }

  // Update attendance record (within the edit window)
  Future<void> updateAttendance(AttendanceModel attendance) async {
    await _api.call('attendance.update', {
      'id': attendance.id,
      'checkIn': attendance.checkIn?.toJson(),
      'checkOut': attendance.checkOut?.toJson(),
      'notes': attendance.notes,
    });
  }

  Future<void> deleteAttendance(String attendanceId) async {
    await _api.call('attendance.delete', {'id': attendanceId});
  }

  Future<Map<String, dynamic>> getUnitStats(String unitId, {DateTime? startDate, DateTime? endDate}) async {
    final attendance = await getUnitAttendance(unitId, startDate: startDate, endDate: endDate);
    int totalCheckIns = 0;
    int totalCheckOuts = 0;
    int lateCount = 0;
    double totalHours = 0;
    final uniqueUsers = <String>{};

    for (final record in attendance) {
      if (record.isCheckedIn) totalCheckIns++;
      if (record.isCheckedOut) totalCheckOuts++;
      if (record.isLate) lateCount++;
      if (record.totalHours != null) totalHours += record.totalHours!;
      uniqueUsers.add(record.userId);
    }

    return {
      'totalRecords': attendance.length,
      'totalCheckIns': totalCheckIns,
      'totalCheckOuts': totalCheckOuts,
      'lateCount': lateCount,
      'totalHours': totalHours,
      'averageHours': attendance.isEmpty ? 0 : totalHours / attendance.length,
      'uniqueUsers': uniqueUsers.length,
    };
  }
}
