// Attendance Provider - Riverpod state management for attendance

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/attendance_service.dart';
import 'auth_provider.dart';

// Attendance state
class AttendanceState {
  final AttendanceModel? todayRecord;
  final List<AttendanceModel> history;
  final bool isLoading;
  final String? error;

  const AttendanceState({
    this.todayRecord,
    this.history = const [],
    this.isLoading = false,
    this.error,
  });

  AttendanceState copyWith({
    AttendanceModel? todayRecord,
    List<AttendanceModel>? history,
    bool? isLoading,
    String? error,
  }) {
    return AttendanceState(
      todayRecord: todayRecord ?? this.todayRecord,
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  bool get isCheckedIn => todayRecord?.isCurrentlyWorking ?? false;
  bool get isCheckedOut => todayRecord?.isCheckedOut ?? false;
}

// Attendance notifier
class AttendanceNotifier extends StateNotifier<AttendanceState> {
  final AttendanceService _attendanceService;
  final String? _userId;
  final String? _unitId;

  AttendanceNotifier(
    this._attendanceService,
    UserModel? user,
  )   : _userId = user?.id,
        _unitId = user?.unitId,
        super(const AttendanceState()) {
    if (_userId != null) {
      _init();
    }
  }

  Future<void> _init() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      await _loadTodayRecord();
      if (!mounted) return;
      await _loadHistory();
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (mounted) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  Future<void> _loadTodayRecord() async {
    if (_userId == null || !mounted) return;
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final record = await _attendanceService.getTodayRecord(_userId!, dateStr);
    if (mounted) {
      state = state.copyWith(todayRecord: record);
    }
  }

  Future<void> _loadHistory() async {
    if (_userId == null || !mounted) return;
    final history = await _attendanceService.getUserAttendance(_userId!);
    if (mounted) {
      state = state.copyWith(history: history);
    }
  }

  Future<void> checkIn({
    required double latitude,
    required double longitude,
    required String address,
    bool isMocked = false,
    String? photoUrl,
    String? notes,
  }) async {
    if (_userId == null || !mounted) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final attendance = await _attendanceService.checkIn(
        userId: _userId!,
        unitId: _unitId ?? '',
        latitude: latitude,
        longitude: longitude,
        address: address,
        isMocked: isMocked,
        photoUrl: photoUrl,
        notes: notes,
      );
      if (mounted) {
        // Set state directly with the new attendance record
        state = state.copyWith(todayRecord: attendance, isLoading: false);
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  Future<void> checkOut({
    required double latitude,
    required double longitude,
    required String address,
    bool isMocked = false,
    String? photoUrl,
    String? notes,
  }) async {
    if (_userId == null || !mounted) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final record = await _attendanceService.checkOut(
        userId: _userId!,
        latitude: latitude,
        longitude: longitude,
        address: address,
        isMocked: isMocked,
        photoUrl: photoUrl,
        notes: notes,
      );
      if (mounted) {
        state = state.copyWith(todayRecord: record, isLoading: false);
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
    required String address,
    bool isMocked = false,
    String? photoUrl,
  }) async {
    if (_userId == null || !mounted) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final today = DateTime.now();
      final dateStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final existing = await _attendanceService.getTodayRecord(_userId!, dateStr);
      if (existing == null || !existing.isCurrentlyWorking) {
        throw Exception('Anda belum daftar masuk hari ini.');
      }

      final updatedCheckIn = GeoCheckIn(
        time: existing.checkIn!.time, // keep original check-in time
        latitude: latitude,
        longitude: longitude,
        address: address,
        isMocked: isMocked,
        photoUrl: photoUrl,
      );

      final updated = existing.copyWith(
        checkIn: updatedCheckIn,
        updatedAt: DateTime.now(),
      );

      await _attendanceService.updateAttendance(updated);

      if (mounted) {
        await _loadTodayRecord();
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  Future<void> refresh() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      await _loadTodayRecord();
      if (!mounted) return;
      await _loadHistory();
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (mounted) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

// Providers
final attendanceServiceProvider = Provider<AttendanceService>((ref) {
  return AttendanceService();
});

final attendanceProvider = StateNotifierProvider<AttendanceNotifier, AttendanceState>((ref) {
  final service = ref.watch(attendanceServiceProvider);
  final user = ref.watch(currentUserProvider);
  return AttendanceNotifier(service, user);
});

// Convenience providers
final todayAttendanceProvider = Provider<AttendanceModel?>((ref) {
  return ref.watch(attendanceProvider).todayRecord;
});

final isCheckedInProvider = Provider<bool>((ref) {
  return ref.watch(attendanceProvider).isCheckedIn;
});

final attendanceHistoryProvider = Provider<List<AttendanceModel>>((ref) {
  return ref.watch(attendanceProvider).history;
});
