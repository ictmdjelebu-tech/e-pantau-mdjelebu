// Monitoring Models - sites, schedules, inspection reports, follow-up issues
// and the YDP dashboard summary for e-PANTAU MDJ.

import '../utils/json_utils.dart';
import 'task_model.dart';

// ---------------------------------------------------------------------------
// Lokasi pemantauan
// ---------------------------------------------------------------------------

class SiteModel {
  final String id;
  final String name;
  final String category;
  final String address;
  final double? latitude;
  final double? longitude;
  final int radiusMeters;
  final String unitId;
  final String? notes;
  final bool isActive;

  SiteModel({
    required this.id,
    required this.name,
    this.category = '',
    this.address = '',
    this.latitude,
    this.longitude,
    this.radiusMeters = 200,
    required this.unitId,
    this.notes,
    this.isActive = true,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  factory SiteModel.fromJson(Map<String, dynamic> json) => SiteModel(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        category: json['category'] ?? '',
        address: json['address'] ?? '',
        latitude: asDouble(json['latitude']),
        longitude: asDouble(json['longitude']),
        radiusMeters: asInt(json['radiusMeters'], 200),
        unitId: json['unitId'] ?? '',
        notes: asString(json['notes']),
        isActive: asBool(json['isActive'], true),
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'name': name,
        'category': category,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
        'unitId': unitId,
        'notes': notes,
        'isActive': isActive,
      };
}

/// Suggested categories from the e-PANTAU proposal.
const siteCategories = <String>[
  'Tandas Awam',
  'Kawasan Pentadbiran',
  'Kebersihan Premis',
  'Penyelenggaraan',
  'Taman Awam',
  'Landskap',
  'Pasar Awam',
  'Kemudahan Awam',
  'Lain-lain',
];

// ---------------------------------------------------------------------------
// Jadual pemantauan berkala
// ---------------------------------------------------------------------------

enum ScheduleFrequency { daily, weekly, monthly }

const weekdayNames = <int, String>{
  1: 'Isnin',
  2: 'Selasa',
  3: 'Rabu',
  4: 'Khamis',
  5: 'Jumaat',
  6: 'Sabtu',
  7: 'Ahad',
};

class ScheduleModel {
  final String id;
  final String title;
  final String category;
  final String description;
  final String siteId;
  final String siteName;
  final String unitId;
  final String assignedTo;
  final String assignedToName;
  final ScheduleFrequency frequency;
  final List<int> daysOfWeek;
  final int dayOfMonth;
  final String dueTime;
  final String startDate;
  final String? endDate;
  final bool requirePhoto;
  final int minPhotos;
  final bool requireGps;
  final TaskPriority priority;
  final bool isActive;
  final String createdByName;

  ScheduleModel({
    this.id = '',
    required this.title,
    this.category = '',
    this.description = '',
    this.siteId = '',
    this.siteName = '',
    this.unitId = '',
    required this.assignedTo,
    this.assignedToName = '',
    this.frequency = ScheduleFrequency.weekly,
    this.daysOfWeek = const [],
    this.dayOfMonth = 1,
    this.dueTime = '17:00',
    required this.startDate,
    this.endDate,
    this.requirePhoto = true,
    this.minPhotos = 1,
    this.requireGps = true,
    this.priority = TaskPriority.medium,
    this.isActive = true,
    this.createdByName = '',
  });

  /// e.g. "2 kali seminggu (Isnin, Khamis), sebelum 17:00"
  String get frequencyLabel {
    switch (frequency) {
      case ScheduleFrequency.daily:
        return 'Setiap hari, sebelum $dueTime';
      case ScheduleFrequency.weekly:
        final days = ([...daysOfWeek]..sort()).map((d) => weekdayNames[d] ?? '$d').join(', ');
        final times = daysOfWeek.length == 1 ? 'Seminggu sekali' : '${daysOfWeek.length} kali seminggu';
        return '$times ($days), sebelum $dueTime';
      case ScheduleFrequency.monthly:
        return 'Setiap bulan pada hari ke-$dayOfMonth, sebelum $dueTime';
    }
  }

  factory ScheduleModel.fromJson(Map<String, dynamic> json) => ScheduleModel(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        category: json['category'] ?? '',
        description: json['description'] ?? '',
        siteId: json['siteId'] ?? '',
        siteName: json['siteName'] ?? '',
        unitId: json['unitId'] ?? '',
        assignedTo: json['assignedTo'] ?? '',
        assignedToName: json['assignedToName'] ?? '',
        frequency: ScheduleFrequency.values.firstWhere((f) => f.name == json['frequency'],
            orElse: () => ScheduleFrequency.weekly),
        daysOfWeek: asList(json['daysOfWeek'], (e) => asInt(e)),
        dayOfMonth: asInt(json['dayOfMonth'], 1),
        dueTime: json['dueTime'] ?? '17:00',
        startDate: json['startDate'] ?? '',
        endDate: asString(json['endDate']),
        requirePhoto: asBool(json['requirePhoto'], true),
        minPhotos: asInt(json['minPhotos'], 1),
        requireGps: asBool(json['requireGps'], true),
        priority: TaskPriority.values.firstWhere((p) => p.name == json['priority'], orElse: () => TaskPriority.medium),
        isActive: asBool(json['isActive'], true),
        createdByName: json['createdByName'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'title': title,
        'category': category,
        'description': description,
        'siteId': siteId,
        'siteName': siteName,
        'unitId': unitId,
        'assignedTo': assignedTo,
        'frequency': frequency.name,
        'daysOfWeek': daysOfWeek,
        'dayOfMonth': dayOfMonth,
        'dueTime': dueTime,
        'startDate': startDate,
        'endDate': endDate,
        'requirePhoto': requirePhoto,
        'minPhotos': minPhotos,
        'requireGps': requireGps,
        'priority': priority.name,
        'isActive': isActive,
      };
}

// ---------------------------------------------------------------------------
// Laporan pemeriksaan
// ---------------------------------------------------------------------------

enum SiteCondition { baik, sederhana, perluTindakan }

const conditionLabels = <SiteCondition, String>{
  SiteCondition.baik: 'Baik',
  SiteCondition.sederhana: 'Sederhana',
  SiteCondition.perluTindakan: 'Perlu Tindakan',
};

String conditionToJson(SiteCondition c) => c == SiteCondition.perluTindakan ? 'perlu_tindakan' : c.name;

SiteCondition conditionFromJson(String? s) {
  switch (s) {
    case 'perlu_tindakan':
      return SiteCondition.perluTindakan;
    case 'sederhana':
      return SiteCondition.sederhana;
    default:
      return SiteCondition.baik;
  }
}

class InspectionReport {
  final String id;
  final String taskId;
  final String siteName;
  final String unitId;
  final String officerId;
  final String officerName;
  final DateTime? startedAt;
  final DateTime submittedAt;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final bool isMocked;
  final String address;
  final int? distanceMeters;
  final bool? withinRadius;
  final SiteCondition condition;
  final String notes;
  final List<String> photos;
  final int issueCount;
  final bool submittedLate;

  InspectionReport({
    required this.id,
    required this.taskId,
    this.siteName = '',
    this.unitId = '',
    required this.officerId,
    required this.officerName,
    this.startedAt,
    required this.submittedAt,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.isMocked = false,
    this.address = '',
    this.distanceMeters,
    this.withinRadius,
    this.condition = SiteCondition.baik,
    this.notes = '',
    this.photos = const [],
    this.issueCount = 0,
    this.submittedLate = false,
  });

  bool get hasGps => latitude != null && longitude != null;

  factory InspectionReport.fromJson(Map<String, dynamic> json) => InspectionReport(
        id: json['id'] ?? '',
        taskId: json['taskId'] ?? '',
        siteName: json['siteName'] ?? '',
        unitId: json['unitId'] ?? '',
        officerId: json['officerId'] ?? '',
        officerName: json['officerName'] ?? '',
        startedAt: parseDate(json['startedAt']),
        submittedAt: parseDateOr(json['submittedAt']),
        latitude: asDouble(json['latitude']),
        longitude: asDouble(json['longitude']),
        accuracy: asDouble(json['accuracy']),
        isMocked: asBool(json['isMocked']),
        address: json['address'] ?? '',
        distanceMeters: json['distanceMeters'] == null ? null : asInt(json['distanceMeters']),
        withinRadius: json['withinRadius'] == null ? null : asBool(json['withinRadius']),
        condition: conditionFromJson(json['condition']),
        notes: json['notes'] ?? '',
        photos: asList(json['photos'], (e) => e.toString()),
        issueCount: asInt(json['issueCount']),
        submittedLate: asBool(json['submittedLate']),
      );
}

// ---------------------------------------------------------------------------
// Isu susulan
// ---------------------------------------------------------------------------

enum IssueStatus { open, inProgress, resolved }

enum IssueSeverity { low, medium, high }

const issueStatusLabels = <IssueStatus, String>{
  IssueStatus.open: 'BELUM DIAMBIL TINDAKAN',
  IssueStatus.inProgress: 'DALAM TINDAKAN',
  IssueStatus.resolved: 'SELESAI',
};

const issueSeverityLabels = <IssueSeverity, String>{
  IssueSeverity.low: 'Rendah',
  IssueSeverity.medium: 'Sederhana',
  IssueSeverity.high: 'Tinggi',
};

class IssueAction {
  final DateTime at;
  final String byName;
  final IssueStatus status;
  final String note;

  IssueAction({required this.at, required this.byName, required this.status, required this.note});

  factory IssueAction.fromJson(Map<String, dynamic> json) => IssueAction(
        at: parseDateOr(json['at']),
        byName: json['byName'] ?? '',
        status: IssueStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => IssueStatus.open),
        note: json['note'] ?? '',
      );
}

class IssueModel {
  final String id;
  final String title;
  final String description;
  final IssueSeverity severity;
  final IssueStatus status;
  final String? taskId;
  final String siteName;
  final String unitId;
  final String reportedBy;
  final String reportedByName;
  final String? assignedTo;
  final String? assignedToName;
  final String? photoUrl;
  final List<IssueAction> actions;
  final DateTime? resolvedAt;
  final String? resolvedBy;
  final DateTime createdAt;

  IssueModel({
    required this.id,
    required this.title,
    this.description = '',
    this.severity = IssueSeverity.medium,
    this.status = IssueStatus.open,
    this.taskId,
    this.siteName = '',
    this.unitId = '',
    required this.reportedBy,
    required this.reportedByName,
    this.assignedTo,
    this.assignedToName,
    this.photoUrl,
    this.actions = const [],
    this.resolvedAt,
    this.resolvedBy,
    required this.createdAt,
  });

  bool get isOpen => status != IssueStatus.resolved;
  int get ageDays => DateTime.now().difference(createdAt).inDays;

  factory IssueModel.fromJson(Map<String, dynamic> json) => IssueModel(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        severity: IssueSeverity.values.firstWhere((s) => s.name == json['severity'], orElse: () => IssueSeverity.medium),
        status: IssueStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => IssueStatus.open),
        taskId: asString(json['taskId']),
        siteName: json['siteName'] ?? '',
        unitId: json['unitId'] ?? '',
        reportedBy: json['reportedBy'] ?? '',
        reportedByName: json['reportedByName'] ?? '',
        assignedTo: asString(json['assignedTo']),
        assignedToName: asString(json['assignedToName']),
        photoUrl: asString(json['photoUrl']),
        actions: asList(json['actions'], (e) => IssueAction.fromJson(asMap(e))),
        resolvedAt: parseDate(json['resolvedAt']),
        resolvedBy: asString(json['resolvedBy']),
        createdAt: parseDateOr(json['createdAt']),
      );
}

/// Issue typed in by an officer while filling a report (not yet saved).
class IssueDraft {
  String title;
  String description;
  IssueSeverity severity;

  IssueDraft({this.title = '', this.description = '', this.severity = IssueSeverity.medium});

  Map<String, dynamic> toJson() => {'title': title, 'description': description, 'severity': severity.name};
}

// ---------------------------------------------------------------------------
// Log perubahan (tukar pegawai / jadual semula / batal)
// ---------------------------------------------------------------------------

class ChangeLogEntry {
  final String action;
  final String fromValue;
  final String toValue;
  final String reason;
  final String byName;
  final DateTime createdAt;

  ChangeLogEntry({
    required this.action,
    required this.fromValue,
    required this.toValue,
    required this.reason,
    required this.byName,
    required this.createdAt,
  });

  String get actionLabel {
    switch (action) {
      case 'reassign':
        return 'Tukar pegawai';
      case 'reschedule':
        return 'Jadual semula';
      case 'cancel':
        return 'Dibatalkan';
      default:
        return action;
    }
  }

  factory ChangeLogEntry.fromJson(Map<String, dynamic> json) => ChangeLogEntry(
        action: json['action'] ?? '',
        fromValue: json['fromValue'] ?? '',
        toValue: json['toValue'] ?? '',
        reason: json['reason'] ?? '',
        byName: json['byName'] ?? '',
        createdAt: parseDateOr(json['createdAt']),
      );
}

class TaskDetail {
  final TaskModel task;
  final InspectionReport? report;
  final List<IssueModel> issues;
  final List<ChangeLogEntry> changes;

  TaskDetail({required this.task, this.report, this.issues = const [], this.changes = const []});

  factory TaskDetail.fromJson(Map<String, dynamic> json) => TaskDetail(
        task: TaskModel.fromJson(asMap(json['task'])),
        report: json['report'] == null ? null : InspectionReport.fromJson(asMap(json['report'])),
        issues: asList(json['issues'], (e) => IssueModel.fromJson(asMap(e))),
        changes: asList(json['changes'], (e) => ChangeLogEntry.fromJson(asMap(e))),
      );
}

// ---------------------------------------------------------------------------
// Dashboard YDP
// ---------------------------------------------------------------------------

class ComplianceCounts {
  final int total;
  final int onTime;
  final int completedLate;
  final int pending;
  final int late;
  final int cancelled;
  final double? complianceRate;

  const ComplianceCounts({
    this.total = 0,
    this.onTime = 0,
    this.completedLate = 0,
    this.pending = 0,
    this.late = 0,
    this.cancelled = 0,
    this.complianceRate,
  });

  int get completed => onTime + completedLate;

  factory ComplianceCounts.fromJson(Map<String, dynamic> json) => ComplianceCounts(
        total: asInt(json['total']),
        onTime: asInt(json['onTime']),
        completedLate: asInt(json['completedLate']),
        pending: asInt(json['pending']),
        late: asInt(json['late']),
        cancelled: asInt(json['cancelled']),
        complianceRate: asDouble(json['complianceRate']),
      );
}

class UnitCompliance {
  final String unitId;
  final String unitName;
  final ComplianceCounts counts;

  UnitCompliance({required this.unitId, required this.unitName, required this.counts});

  factory UnitCompliance.fromJson(Map<String, dynamic> json) => UnitCompliance(
        unitId: json['unitId'] ?? '',
        unitName: json['unitName'] ?? '-',
        counts: ComplianceCounts.fromJson(json),
      );
}

class OfficerCompliance {
  final String userId;
  final String name;
  final String unitName;
  final ComplianceCounts counts;

  OfficerCompliance({required this.userId, required this.name, required this.unitName, required this.counts});

  factory OfficerCompliance.fromJson(Map<String, dynamic> json) => OfficerCompliance(
        userId: json['userId'] ?? '',
        name: json['name'] ?? '',
        unitName: json['unitName'] ?? '-',
        counts: ComplianceCounts.fromJson(json),
      );
}

class DayCompliance {
  final String date;
  final ComplianceCounts counts;

  DayCompliance({required this.date, required this.counts});

  factory DayCompliance.fromJson(Map<String, dynamic> json) =>
      DayCompliance(date: json['date'] ?? '', counts: ComplianceCounts.fromJson(json));
}

class SiteMissed {
  final String siteId;
  final String siteName;
  final int missed;
  final int completedLate;

  SiteMissed({required this.siteId, required this.siteName, required this.missed, required this.completedLate});

  factory SiteMissed.fromJson(Map<String, dynamic> json) => SiteMissed(
        siteId: json['siteId'] ?? '',
        siteName: json['siteName'] ?? '',
        missed: asInt(json['missed']),
        completedLate: asInt(json['completedLate']),
      );
}

class DashboardSummary {
  final String from;
  final String to;
  final String? unitId;
  final DateTime generatedAt;
  final ComplianceCounts totals;
  final ComplianceCounts directives;
  final List<UnitCompliance> byUnit;
  final List<OfficerCompliance> byOfficer;
  final List<DayCompliance> byDay;
  final List<SiteMissed> topMissedSites;
  final List<TaskModel> lateTasks;
  final List<TaskModel> dueSoon;
  final int issuesOpen;
  final int issuesInProgress;
  final int issuesResolved;
  final List<IssueModel> openIssues;
  final int inspections;
  final List<InspectionReport> recentReports;

  DashboardSummary({
    required this.from,
    required this.to,
    this.unitId,
    required this.generatedAt,
    required this.totals,
    required this.directives,
    required this.byUnit,
    required this.byOfficer,
    required this.byDay,
    required this.topMissedSites,
    required this.lateTasks,
    required this.dueSoon,
    required this.issuesOpen,
    required this.issuesInProgress,
    required this.issuesResolved,
    required this.openIssues,
    required this.inspections,
    required this.recentReports,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final period = asMap(json['period']);
    final issues = asMap(json['issues']);
    return DashboardSummary(
      from: period['from'] ?? '',
      to: period['to'] ?? '',
      unitId: asString(json['unitId']),
      generatedAt: parseDateOr(json['generatedAt']),
      totals: ComplianceCounts.fromJson(asMap(json['totals'])),
      directives: ComplianceCounts.fromJson(asMap(json['directives'])),
      byUnit: asList(json['byUnit'], (e) => UnitCompliance.fromJson(asMap(e))),
      byOfficer: asList(json['byOfficer'], (e) => OfficerCompliance.fromJson(asMap(e))),
      byDay: asList(json['byDay'], (e) => DayCompliance.fromJson(asMap(e))),
      topMissedSites: asList(json['topMissedSites'], (e) => SiteMissed.fromJson(asMap(e))),
      lateTasks: asList(json['lateTasks'], (e) => TaskModel.fromJson(asMap(e))),
      dueSoon: asList(json['dueSoon'], (e) => TaskModel.fromJson(asMap(e))),
      issuesOpen: asInt(issues['open']),
      issuesInProgress: asInt(issues['inProgress']),
      issuesResolved: asInt(issues['resolved']),
      openIssues: asList(issues['openList'], (e) => IssueModel.fromJson(asMap(e))),
      inspections: asInt(json['inspections']),
      recentReports: asList(json['recentReports'], (e) => InspectionReport.fromJson(asMap(e))),
    );
  }
}
