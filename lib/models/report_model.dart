// Report Model - Generated reports for e-PANTAU MDJ

import '../utils/json_utils.dart';

enum ReportType { daily, weekly, monthly }

enum ReportStatus { generating, ready, failed }

class ReportSummary {
  final int totalOfficers;
  final int totalCheckIns;
  final int totalCheckOuts;
  final double averageHours;
  final int lateCount;
  final int fieldVisits;

  ReportSummary({
    required this.totalOfficers,
    required this.totalCheckIns,
    required this.totalCheckOuts,
    required this.averageHours,
    required this.lateCount,
    required this.fieldVisits,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      totalOfficers: asInt(json['totalOfficers'], 0),
      totalCheckIns: asInt(json['totalCheckIns'], 0),
      totalCheckOuts: asInt(json['totalCheckOuts'], 0),
      averageHours: asDouble(json['averageHours']) ?? 0.0,
      lateCount: asInt(json['lateCount'], 0),
      fieldVisits: asInt(json['fieldVisits'], 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalOfficers': totalOfficers,
      'totalCheckIns': totalCheckIns,
      'totalCheckOuts': totalCheckOuts,
      'averageHours': averageHours,
      'lateCount': lateCount,
      'fieldVisits': fieldVisits,
    };
  }
}

class ReportPeriod {
  final DateTime startDate;
  final DateTime endDate;

  ReportPeriod({
    required this.startDate,
    required this.endDate,
  });

  factory ReportPeriod.fromJson(Map<String, dynamic> json) {
    return ReportPeriod(
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startDate': startDate.toIso8601String().split('T')[0],
      'endDate': endDate.toIso8601String().split('T')[0],
    };
  }

  String get displayRange {
    return '${startDate.day}/${startDate.month}/${startDate.year} - ${endDate.day}/${endDate.month}/${endDate.year}';
  }
}

class ReportModel {
  final String id;
  final ReportType type;
  final String? unitId;
  final String generatedBy;
  final DateTime generatedAt;
  final ReportPeriod period;
  final ReportSummary summary;
  final String? pdfUrl;
  final ReportStatus status;
  final DateTime createdAt;

  ReportModel({
    required this.id,
    required this.type,
    this.unitId,
    required this.generatedBy,
    required this.generatedAt,
    required this.period,
    required this.summary,
    this.pdfUrl,
    this.status = ReportStatus.generating,
    required this.createdAt,
  });

  String get typeDisplayName {
    switch (type) {
      case ReportType.daily:
        return 'Laporan Harian';
      case ReportType.weekly:
        return 'Laporan Mingguan';
      case ReportType.monthly:
        return 'Laporan Bulanan';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case ReportStatus.generating:
        return 'Sedang dijana...';
      case ReportStatus.ready:
        return 'Sedia';
      case ReportStatus.failed:
        return 'Gagal';
    }
  }

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] ?? '',
      type: _parseType(json['type']),
      unitId: json['unitId'],
      generatedBy: json['generatedBy'] ?? '',
      generatedAt: parseDateOr(json['generatedAt']),
      period: ReportPeriod.fromJson(json['period'] ?? {}),
      summary: ReportSummary.fromJson(json['summary'] ?? {}),
      pdfUrl: json['pdfUrl'],
      status: _parseStatus(json['status']),
      createdAt: parseDateOr(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'unitId': unitId,
      'generatedBy': generatedBy,
      'generatedAt': dateToJson(generatedAt),
      'period': period.toJson(),
      'summary': summary.toJson(),
      'pdfUrl': pdfUrl,
      'status': status.name,
      'createdAt': dateToJson(createdAt),
    };
  }

  ReportModel copyWith({
    String? id,
    ReportType? type,
    String? unitId,
    String? generatedBy,
    DateTime? generatedAt,
    ReportPeriod? period,
    ReportSummary? summary,
    String? pdfUrl,
    ReportStatus? status,
    DateTime? createdAt,
  }) {
    return ReportModel(
      id: id ?? this.id,
      type: type ?? this.type,
      unitId: unitId ?? this.unitId,
      generatedBy: generatedBy ?? this.generatedBy,
      generatedAt: generatedAt ?? this.generatedAt,
      period: period ?? this.period,
      summary: summary ?? this.summary,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static ReportType _parseType(String? type) {
    switch (type) {
      case 'daily':
        return ReportType.daily;
      case 'weekly':
        return ReportType.weekly;
      case 'monthly':
        return ReportType.monthly;
      default:
        return ReportType.daily;
    }
  }

  static ReportStatus _parseStatus(String? status) {
    switch (status) {
      case 'generating':
        return ReportStatus.generating;
      case 'ready':
        return ReportStatus.ready;
      case 'failed':
        return ReportStatus.failed;
      default:
        return ReportStatus.generating;
    }
  }
}
