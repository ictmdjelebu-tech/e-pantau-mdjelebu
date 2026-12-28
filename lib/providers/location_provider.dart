// Location Provider - Riverpod state management for location sharing

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/location_log_service.dart';
import 'auth_provider.dart';

// Location state
class LocationState {
  final List<LocationLogModel> logs;
  final LocationLogModel? lastLocation;
  final bool isLoading;
  final String? error;

  const LocationState({
    this.logs = const [],
    this.lastLocation,
    this.isLoading = false,
    this.error,
  });

  LocationState copyWith({
    List<LocationLogModel>? logs,
    LocationLogModel? lastLocation,
    bool? isLoading,
    String? error,
  }) {
    return LocationState(
      logs: logs ?? this.logs,
      lastLocation: lastLocation ?? this.lastLocation,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Location notifier
class LocationNotifier extends StateNotifier<LocationState> {
  final LocationLogService _locationService;
  final String? _userId;
  final String? _unitId;

  LocationNotifier(this._locationService, this._userId, this._unitId)
      : super(const LocationState()) {
    if (_userId != null) {
      _init();
    }
  }

  Future<void> _init() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      await _loadLogs();
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> _loadLogs() async {
    if (_userId == null) return;
    final logs = await _locationService.getUserLogs(_userId!);
    if (!mounted) return;
    state = state.copyWith(
      logs: logs,
      lastLocation: logs.isNotEmpty ? logs.first : null,
    );
  }

  Future<void> shareLocation({
    required double latitude,
    required double longitude,
    required String address,
    required String status,
    required String activityTitle,
    required String activityDescription,
    String? customStatus,
    String? photoUrl,
    bool isMocked = false,
    List<String> sharedWith = const [],
  }) async {
    if (_userId == null || _unitId == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final log = await _locationService.createLog(
        userId: _userId!,
        userName: '', // Will be filled by service
        unitId: _unitId!,
        latitude: latitude,
        longitude: longitude,
        address: address,
        status: status,
        activityTitle: activityTitle,
        activityDescription: activityDescription,
        customStatus: customStatus,
        photoUrl: photoUrl,
        isMocked: isMocked,
        sharedWith: sharedWith,
      );

      final newLogs = [log, ...state.logs];
      state = state.copyWith(
        logs: newLogs,
        lastLocation: log,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> updateLog(
    String logId, {
    String? status,
    String? customStatus,
    String? activityTitle,
    String? activityDescription,
  }) async {
    if (_userId == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      await _locationService.updateLog(
        logId: logId,
        editedBy: _userId!,
        status: status,
        customStatus: customStatus,
        activityTitle: activityTitle,
        activityDescription: activityDescription,
      );
      await _loadLogs();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> deleteLog(String logId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _locationService.deleteLog(logId);
      await _loadLogs();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    try {
      await _loadLogs();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

// Providers
final locationLogServiceProvider = Provider<LocationLogService>((ref) {
  return LocationLogService();
});

final locationProvider = StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  final service = ref.watch(locationLogServiceProvider);
  final userId = ref.watch(currentUserProvider)?.id;
  final unitId = ref.watch(currentUserProvider)?.unitId;
  return LocationNotifier(service, userId, unitId);
});

// Convenience providers
final userLocationLogsProvider = Provider<List<LocationLogModel>>((ref) {
  return ref.watch(locationProvider).logs;
});

final lastLocationProvider = Provider<LocationLogModel?>((ref) {
  return ref.watch(locationProvider).lastLocation;
});
