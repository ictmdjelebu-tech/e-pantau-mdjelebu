// Monitoring Service - sites, schedules, inspection reports, follow-up issues
// and the YDP dashboard via the e-PANTAU API.

import '../models/models.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';
import 'photo_service.dart';

class SubmitReportResult {
  final InspectionReport report;
  final TaskModel task;
  final List<IssueModel> issues;

  SubmitReportResult({required this.report, required this.task, required this.issues});
}

class MonitoringService {
  final ApiClient _api;

  MonitoringService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  // ---------- Lokasi ----------

  Future<List<SiteModel>> getSites({String? unitId, bool includeInactive = false}) async {
    return mapList(
      await _api.call('sites.list', {if (unitId != null) 'unitId': unitId, 'includeInactive': includeInactive}),
      SiteModel.fromJson,
    );
  }

  Future<SiteModel> saveSite(SiteModel site) async {
    return SiteModel.fromJson(Map<String, dynamic>.from(await _api.call('sites.save', site.toJson())));
  }

  Future<void> deleteSite(String id) async {
    await _api.call('sites.delete', {'id': id});
  }

  // ---------- Jadual ----------

  Future<List<ScheduleModel>> getSchedules({String? unitId, bool includeInactive = false}) async {
    return mapList(
      await _api.call('schedules.list', {if (unitId != null) 'unitId': unitId, 'includeInactive': includeInactive}),
      ScheduleModel.fromJson,
    );
  }

  /// Returns the saved schedule and how many task instances were generated.
  Future<(ScheduleModel, int)> saveSchedule(ScheduleModel schedule, {String? reason}) async {
    final data = Map<String, dynamic>.from(
        await _api.call('schedules.save', {...schedule.toJson(), if (reason != null) 'reason': reason}));
    return (ScheduleModel.fromJson(data), asInt(data['generated']));
  }

  Future<void> deleteSchedule(String id, {String? reason}) async {
    await _api.call('schedules.delete', {'id': id, 'reason': reason});
  }

  // ---------- Laporan pemeriksaan ----------

  Future<SubmitReportResult> submitReport({
    required String taskId,
    required SiteCondition condition,
    required String notes,
    required List<EncodedPhoto> photos,
    required List<IssueDraft> issues,
    DateTime? startedAt,
    double? latitude,
    double? longitude,
    double? accuracy,
    bool isMocked = false,
    String? address,
  }) async {
    final data = Map<String, dynamic>.from(await _api.call('reports.submit', {
      'taskId': taskId,
      'condition': conditionToJson(condition),
      'notes': notes,
      'photos': photos.map((p) => p.toJson()).toList(),
      'issues': issues.where((i) => i.title.trim().isNotEmpty).map((i) => i.toJson()).toList(),
      'startedAt': dateToJson(startedAt),
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'isMocked': isMocked,
      'address': address,
    }));
    return SubmitReportResult(
      report: InspectionReport.fromJson(asMap(data['report'])),
      task: TaskModel.fromJson(asMap(data['task'])),
      issues: asList(data['issues'], (e) => IssueModel.fromJson(asMap(e))),
    );
  }

  Future<List<InspectionReport>> getReports({String? siteId, String? officerId, String? unitId, DateTime? from, DateTime? to}) async {
    return mapList(
      await _api.call('reports.list', {
        if (siteId != null) 'siteId': siteId,
        if (officerId != null) 'officerId': officerId,
        if (unitId != null) 'unitId': unitId,
        if (from != null) 'from': ymd(from),
        if (to != null) 'to': ymd(to),
      }),
      InspectionReport.fromJson,
    );
  }

  // ---------- Isu susulan ----------

  Future<List<IssueModel>> getIssues({List<IssueStatus>? statuses, String? unitId, String? taskId}) async {
    return mapList(
      await _api.call('issues.list', {
        if (statuses != null) 'status': statuses.map((s) => s.name).toList(),
        if (unitId != null) 'unitId': unitId,
        if (taskId != null) 'taskId': taskId,
      }),
      IssueModel.fromJson,
    );
  }

  Future<IssueModel> createIssue({
    required String title,
    String description = '',
    IssueSeverity severity = IssueSeverity.medium,
    String? taskId,
    String? siteId,
    EncodedPhoto? photo,
  }) async {
    return IssueModel.fromJson(Map<String, dynamic>.from(await _api.call('issues.create', {
      'title': title,
      'description': description,
      'severity': severity.name,
      'taskId': taskId,
      'siteId': siteId,
      if (photo != null) 'photo': photo.toJson(),
    })));
  }

  Future<IssueModel> updateIssue(String id, {IssueStatus? status, String? assignedTo, IssueSeverity? severity, String? note}) async {
    return IssueModel.fromJson(Map<String, dynamic>.from(await _api.call('issues.update', {
      'id': id,
      if (status != null) 'status': status.name,
      if (assignedTo != null) 'assignedTo': assignedTo,
      if (severity != null) 'severity': severity.name,
      if (note != null && note.isNotEmpty) 'note': note,
    })));
  }

  // ---------- Dashboard ----------

  Future<DashboardSummary> getDashboard({required DateTime from, required DateTime to, String? unitId}) async {
    return DashboardSummary.fromJson(Map<String, dynamic>.from(await _api.call('dashboard.summary', {
      'from': ymd(from),
      'to': ymd(to),
      if (unitId != null) 'unitId': unitId,
    })));
  }

  Future<String?> uploadPhoto(EncodedPhoto photo) async {
    final data = asMap(await _api.call('files.upload', photo.toJson()));
    return asString(data['url']);
  }
}
