// System Settings Service - reads and writes the Tetapan tab via the e-PANTAU API

import '../models/system_settings_model.dart';
import 'api_client.dart';

class SystemSettingsService {
  final ApiClient _api;

  SystemSettingsService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<SystemSettings> getSettings() async {
    final data = await _api.call('settings.get');
    return SystemSettings.fromJson(Map<String, dynamic>.from(data));
  }

  Future<SystemSettings> updateSettings(SystemSettings settings) async {
    final data = await _api.call('settings.update', settings.toJson()..remove('id')..remove('updatedAt'));
    return SystemSettings.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> updateField(String field, dynamic value) async {
    await _api.call('settings.update', {field: value});
  }

  /// Runs the deadline sweep now (normally every 15 minutes on the server).
  Future<Map<String, dynamic>> runSweep() async {
    return Map<String, dynamic>.from(await _api.call('system.runSweep'));
  }
}
