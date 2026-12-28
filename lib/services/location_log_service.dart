// Location Log Service - location sharing records via the e-PANTAU API

import '../models/models.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

class LocationLogService {
  final ApiClient _api;

  LocationLogService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<LocationLogModel> createLog({
    required String userId,
    required String userName,
    required String unitId,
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
    final data = await _api.call('locationLogs.create', {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': status,
      'customStatus': customStatus,
      'activityTitle': activityTitle,
      'activityDescription': activityDescription,
      'photoUrl': photoUrl,
      'isMocked': isMocked,
      'sharedWith': sharedWith,
    });
    return LocationLogModel.fromJson(Map<String, dynamic>.from(data));
  }

  // A user's logs (own logs, or an officer in a unit the caller manages)
  Future<List<LocationLogModel>> getUserLogs(String userId, {int limit = 50}) async {
    return mapList(await _api.call('locationLogs.list', {'userId': userId, 'limit': limit}), LocationLogModel.fromJson);
  }

  Future<List<LocationLogModel>> getUnitLogs(String unitId, {int limit = 100, DateTime? since}) async {
    return mapList(
      await _api.call('locationLogs.list', {'unitId': unitId, 'limit': limit, 'since': dateToJson(since)}),
      LocationLogModel.fromJson,
    );
  }

  Map<String, LocationLogModel> _liveMap(dynamic data) {
    final out = <String, LocationLogModel>{};
    asMap(data).forEach((userId, log) => out[userId] = LocationLogModel.fromJson(asMap(log)));
    return out;
  }

  // Most recent location per user in the unit (last 24 hours)
  Future<Map<String, LocationLogModel>> getLiveLocations(String unitId) async {
    return _liveMap(await _api.call('locationLogs.live', {'unitId': unitId}));
  }

  // Most recent location per user across all units (admin / YDP)
  Future<Map<String, LocationLogModel>> getAllLiveLocations() async {
    return _liveMap(await _api.call('locationLogs.live'));
  }

  Future<void> updateLog({
    required String logId,
    required String editedBy,
    String? status,
    String? customStatus,
    String? activityTitle,
    String? activityDescription,
  }) async {
    await _api.call('locationLogs.update', {
      'id': logId,
      if (status != null) 'status': status,
      if (customStatus != null) 'customStatus': customStatus,
      if (activityTitle != null) 'activityTitle': activityTitle,
      if (activityDescription != null) 'activityDescription': activityDescription,
    });
  }

  Future<void> deleteLog(String logId) async {
    await _api.call('locationLogs.delete', {'id': logId});
  }
}
