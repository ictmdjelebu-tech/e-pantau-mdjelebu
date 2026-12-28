// Attendance Model - Check-in/check-out records for e-PANTAU MDJ

import '../utils/json_utils.dart';

enum AttendanceStatus { present, absent, onLeave, fieldDuty }

class GeoCheckIn {
  final DateTime time;
  final double latitude;
  final double longitude;
  final String address;
  final bool isMocked;
  final String? photoUrl;

  GeoCheckIn({
    required this.time,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.isMocked = false,
    this.photoUrl,
  });

  factory GeoCheckIn.fromJson(Map<String, dynamic> json) {
    return GeoCheckIn(
      time: parseDateOr(json['time']),
      latitude: asDouble(json['latitude']) ?? 0.0,
      longitude: asDouble(json['longitude']) ?? 0.0,
      address: json['address'] ?? '',
      isMocked: asBool(json['isMocked'], false),
      photoUrl: json['photoUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'time': dateToJson(time),
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'isMocked': isMocked,
      'photoUrl': photoUrl,
    };
  }
}

class AttendanceModel {
  final String id;
  final String userId;
  final String userName;
  final String unitId;
  final String date; // YYYY-MM-DD format
  final GeoCheckIn? checkIn;
  final GeoCheckIn? checkOut;
  final AttendanceStatus status;
  final String? notes;
  final double? totalHours;
  final bool isLate;
  final DateTime createdAt;
  final DateTime updatedAt;

  AttendanceModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.unitId,
    required this.date,
    this.checkIn,
    this.checkOut,
    this.status = AttendanceStatus.present,
    this.notes,
    this.totalHours,
    this.isLate = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCheckedIn => checkIn != null;
  bool get isCheckedOut => checkOut != null;
  bool get isCurrentlyWorking => isCheckedIn && !isCheckedOut;

  Duration? get duration {
    if (checkIn == null) return null;
    final end = checkOut?.time ?? DateTime.now();
    return end.difference(checkIn!.time);
  }

  String get statusDisplayName {
    switch (status) {
      case AttendanceStatus.present:
        return 'Hadir';
      case AttendanceStatus.absent:
        return 'Tidak hadir';
      case AttendanceStatus.onLeave:
        return 'Cuti';
      case AttendanceStatus.fieldDuty:
        return 'Tugas luar';
    }
  }

  // Check if record is editable (within 15 hours)
  bool get isEditable {
    final now = DateTime.now();
    return now.difference(createdAt).inHours < 15;
  }

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      unitId: json['unitId'] ?? '',
      date: json['date'] ?? '',
      checkIn: json['checkIn'] != null
          ? GeoCheckIn.fromJson(json['checkIn'])
          : null,
      checkOut: json['checkOut'] != null
          ? GeoCheckIn.fromJson(json['checkOut'])
          : null,
      status: _parseStatus(json['status']),
      notes: json['notes'],
      totalHours: asDouble(json['totalHours']),
      isLate: asBool(json['isLate'], false),
      createdAt: parseDateOr(json['createdAt']),
      updatedAt: parseDateOr(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'unitId': unitId,
      'date': date,
      'checkIn': checkIn?.toJson(),
      'checkOut': checkOut?.toJson(),
      'status': status.name,
      'notes': notes,
      'totalHours': totalHours,
      'isLate': isLate,
      'createdAt': dateToJson(createdAt),
      'updatedAt': dateToJson(updatedAt),
    };
  }

  AttendanceModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? unitId,
    String? date,
    GeoCheckIn? checkIn,
    GeoCheckIn? checkOut,
    AttendanceStatus? status,
    String? notes,
    double? totalHours,
    bool? isLate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      unitId: unitId ?? this.unitId,
      date: date ?? this.date,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      totalHours: totalHours ?? this.totalHours,
      isLate: isLate ?? this.isLate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static AttendanceStatus _parseStatus(String? status) {
    switch (status) {
      case 'present':
        return AttendanceStatus.present;
      case 'absent':
        return AttendanceStatus.absent;
      case 'onLeave':
        return AttendanceStatus.onLeave;
      case 'fieldDuty':
        return AttendanceStatus.fieldDuty;
      default:
        return AttendanceStatus.present;
    }
  }
}
