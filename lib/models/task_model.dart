// Task Model - Monitoring tasks for e-PANTAU MDJ.
//
// One model covers both kinds of work (Pilihan C):
//  - source == schedule:  generated automatically from a recurring Jadual
//  - source == directive: one-off instruction (Arahan) from YDP / Ketua Jabatan

import '../utils/json_utils.dart';

enum TaskPriority { low, medium, high, urgent }

enum TaskStatus { pending, inProgress, completed, late, cancelled }

enum TaskType { inspection, locationCheckIn, general }

enum TaskSource { schedule, directive }

/// What the dashboard counts a task as.
enum MonitorBucket { onTime, completedLate, pending, late, cancelled, upcoming }

TaskStatus parseTaskStatus(String? status) {
  switch (status) {
    case 'inProgress':
      return TaskStatus.inProgress;
    case 'completed':
      return TaskStatus.completed;
    case 'late':
      return TaskStatus.late;
    case 'cancelled':
      return TaskStatus.cancelled;
    default:
      return TaskStatus.pending;
  }
}

TaskType _parseTaskType(String? type) {
  switch (type) {
    case 'inspection':
      return TaskType.inspection;
    case 'locationCheckIn':
      return TaskType.locationCheckIn;
    default:
      return TaskType.general;
  }
}

TaskPriority _parsePriority(String? priority) {
  switch (priority) {
    case 'low':
      return TaskPriority.low;
    case 'high':
      return TaskPriority.high;
    case 'urgent':
      return TaskPriority.urgent;
    default:
      return TaskPriority.medium;
  }
}

String priorityLabel(TaskPriority p) {
  switch (p) {
    case TaskPriority.low:
      return 'Rendah';
    case TaskPriority.medium:
      return 'Sederhana';
    case TaskPriority.high:
      return 'Tinggi';
    case TaskPriority.urgent:
      return 'Segera';
  }
}

class TaskAttachment {
  final String name;
  final String url;

  TaskAttachment({
    required this.name,
    required this.url,
  });

  factory TaskAttachment.fromJson(Map<String, dynamic> json) {
    return TaskAttachment(
      name: json['name'] ?? '',
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'url': url,
    };
  }
}

class ProgressUpdate {
  final DateTime timestamp;
  final TaskStatus status;
  final String notes;
  final String updatedBy;

  ProgressUpdate({
    required this.timestamp,
    required this.status,
    required this.notes,
    required this.updatedBy,
  });

  factory ProgressUpdate.fromJson(Map<String, dynamic> json) {
    return ProgressUpdate(
      timestamp: parseDateOr(json['timestamp']),
      status: parseTaskStatus(json['status']),
      notes: json['notes'] ?? '',
      updatedBy: json['updatedBy'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': dateToJson(timestamp),
      'status': status.name,
      'notes': notes,
      'updatedBy': updatedBy,
    };
  }
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String assignedBy;
  final String assignedByName;
  final String assignedByRole;
  final String assignedTo;
  final String assignedToName;
  final String unitId;
  final TaskPriority priority;
  final TaskStatus status;
  final TaskType taskType;
  final TaskSource source;
  final String? scheduleId;
  final String? category;
  final String? siteId;
  final String? siteName;
  final String? locationDescription;
  final String? scheduledDate;
  final DateTime? startAt;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final bool completedLate;
  final String? completionNotes;
  final String? reportId;
  final bool requirePhoto;
  final int minPhotos;
  final bool requireGps;
  final List<TaskAttachment> attachments;
  final List<ProgressUpdate> progressUpdates;
  final DateTime createdAt;
  final DateTime updatedAt;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.assignedBy,
    required this.assignedByName,
    this.assignedByRole = '',
    required this.assignedTo,
    required this.assignedToName,
    required this.unitId,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.pending,
    this.taskType = TaskType.general,
    this.source = TaskSource.directive,
    this.scheduleId,
    this.category,
    this.siteId,
    this.siteName,
    this.locationDescription,
    this.scheduledDate,
    this.startAt,
    this.dueDate,
    this.completedAt,
    this.completedLate = false,
    this.completionNotes,
    this.reportId,
    this.requirePhoto = false,
    this.minPhotos = 0,
    this.requireGps = false,
    this.attachments = const [],
    this.progressUpdates = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  String get priorityDisplayName => priorityLabel(priority);

  String get statusDisplayName {
    switch (bucket) {
      case MonitorBucket.onTime:
        return 'SELESAI';
      case MonitorBucket.completedLate:
        return 'SELESAI (LEWAT)';
      case MonitorBucket.late:
        return 'LEWAT';
      case MonitorBucket.cancelled:
        return 'DIBATALKAN';
      case MonitorBucket.upcoming:
        return 'AKAN DATANG';
      case MonitorBucket.pending:
        return status == TaskStatus.inProgress ? 'SEDANG DILAKSANA' : 'BELUM SELESAI';
    }
  }

  MonitorBucket get bucket {
    switch (status) {
      case TaskStatus.cancelled:
        return MonitorBucket.cancelled;
      case TaskStatus.completed:
        return completedLate ? MonitorBucket.completedLate : MonitorBucket.onTime;
      case TaskStatus.late:
        return MonitorBucket.late;
      case TaskStatus.pending:
      case TaskStatus.inProgress:
        if (isOverdue) return MonitorBucket.late;
        if (!hasStarted) return MonitorBucket.upcoming;
        return MonitorBucket.pending;
    }
  }

  /// The task window has opened (scheduled tasks open at 00:00 on their day).
  bool get hasStarted => startAt == null || !DateTime.now().isBefore(startAt!);

  bool get isOverdue {
    if (dueDate == null || !isOpen) return false;
    return status == TaskStatus.late || DateTime.now().isAfter(dueDate!);
  }

  /// Due within the next [window] and not yet done.
  bool isDueSoon([Duration window = const Duration(hours: 2)]) {
    if (dueDate == null || !isOpen || isOverdue) return false;
    return dueDate!.difference(DateTime.now()) <= window;
  }

  bool get isOpen => status == TaskStatus.pending || status == TaskStatus.inProgress || status == TaskStatus.late;
  bool get isCompleted => status == TaskStatus.completed;
  bool get canBeUpdated => isOpen;
  bool get isDirective => source == TaskSource.directive;
  bool get isFromYdp => assignedByRole == 'ydp';

  /// Needs the full MULA PEMANTAUAN flow (photo / GPS report) rather than a simple "mark done".
  bool get needsReport => requirePhoto || requireGps || taskType == TaskType.inspection;

  String get placeLabel => (siteName?.isNotEmpty ?? false) ? siteName! : (locationDescription ?? '');

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      assignedBy: json['assignedBy'] ?? '',
      assignedByName: json['assignedByName'] ?? '',
      assignedByRole: json['assignedByRole'] ?? '',
      assignedTo: json['assignedTo'] ?? '',
      assignedToName: json['assignedToName'] ?? '',
      unitId: json['unitId'] ?? '',
      priority: _parsePriority(json['priority']),
      status: parseTaskStatus(json['status']),
      taskType: _parseTaskType(json['taskType']),
      source: json['source'] == 'schedule' ? TaskSource.schedule : TaskSource.directive,
      scheduleId: asString(json['scheduleId']),
      category: asString(json['category']),
      siteId: asString(json['siteId']),
      siteName: asString(json['siteName']),
      locationDescription: asString(json['locationDescription']),
      scheduledDate: asString(json['scheduledDate']),
      startAt: parseDate(json['startAt']),
      dueDate: parseDate(json['dueDate']),
      completedAt: parseDate(json['completedAt']),
      completedLate: asBool(json['completedLate']),
      completionNotes: asString(json['completionNotes']),
      reportId: asString(json['reportId']),
      requirePhoto: asBool(json['requirePhoto']),
      minPhotos: asInt(json['minPhotos']),
      requireGps: asBool(json['requireGps']),
      attachments: asList(json['attachments'], (e) => TaskAttachment.fromJson(asMap(e))),
      progressUpdates: asList(json['progressUpdates'], (e) => ProgressUpdate.fromJson(asMap(e))),
      createdAt: parseDateOr(json['createdAt']),
      updatedAt: parseDateOr(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'assignedBy': assignedBy,
      'assignedByName': assignedByName,
      'assignedByRole': assignedByRole,
      'assignedTo': assignedTo,
      'assignedToName': assignedToName,
      'unitId': unitId,
      'priority': priority.name,
      'status': status.name,
      'taskType': taskType.name,
      'source': source.name,
      'scheduleId': scheduleId,
      'category': category,
      'siteId': siteId,
      'siteName': siteName,
      'locationDescription': locationDescription,
      'scheduledDate': scheduledDate,
      'startAt': dateToJson(startAt),
      'dueDate': dateToJson(dueDate),
      'completedAt': dateToJson(completedAt),
      'completedLate': completedLate,
      'completionNotes': completionNotes,
      'reportId': reportId,
      'requirePhoto': requirePhoto,
      'minPhotos': minPhotos,
      'requireGps': requireGps,
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'progressUpdates': progressUpdates.map((e) => e.toJson()).toList(),
      'createdAt': dateToJson(createdAt),
      'updatedAt': dateToJson(updatedAt),
    };
  }

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? assignedTo,
    String? assignedToName,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? dueDate,
    DateTime? completedAt,
    bool? completedLate,
    String? completionNotes,
    String? reportId,
    List<ProgressUpdate>? progressUpdates,
    DateTime? updatedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedBy: assignedBy,
      assignedByName: assignedByName,
      assignedByRole: assignedByRole,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedToName: assignedToName ?? this.assignedToName,
      unitId: unitId,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      taskType: taskType,
      source: source,
      scheduleId: scheduleId,
      category: category,
      siteId: siteId,
      siteName: siteName,
      locationDescription: locationDescription,
      scheduledDate: scheduledDate,
      startAt: startAt,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      completedLate: completedLate ?? this.completedLate,
      completionNotes: completionNotes ?? this.completionNotes,
      reportId: reportId ?? this.reportId,
      requirePhoto: requirePhoto,
      minPhotos: minPhotos,
      requireGps: requireGps,
      attachments: attachments,
      progressUpdates: progressUpdates ?? this.progressUpdates,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
