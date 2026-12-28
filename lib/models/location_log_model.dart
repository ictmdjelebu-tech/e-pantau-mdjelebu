// Location Log Model - Location sharing records for field officers

import '../utils/json_utils.dart';

class EditHistoryEntry {
  final DateTime editedAt;
  final String editedBy;
  final String changes;

  EditHistoryEntry({
    required this.editedAt,
    required this.editedBy,
    required this.changes,
  });

  factory EditHistoryEntry.fromJson(Map<String, dynamic> json) {
    return EditHistoryEntry(
      editedAt: parseDateOr(json['editedAt']),
      editedBy: json['editedBy'] ?? '',
      changes: json['changes'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'editedAt': dateToJson(editedAt),
      'editedBy': editedBy,
      'changes': changes,
    };
  }
}

class LocationLogModel {
  final String id;
  final String userId;
  final String userName;
  final String unitId;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final String address;
  final String status; // Travelling, Inspection, Meeting, etc.
  final String? customStatus;
  final String activityTitle;
  final String activityDescription;
  final String? photoUrl;
  final bool isMocked;
  final bool isEdited;
  final List<EditHistoryEntry> editHistory;
  final List<String> sharedWith; // List of user IDs this location is shared with
  final DateTime createdAt;

  LocationLogModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.unitId,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.status,
    this.customStatus,
    required this.activityTitle,
    required this.activityDescription,
    this.photoUrl,
    this.isMocked = false,
    this.isEdited = false,
    this.editHistory = const [],
    this.sharedWith = const [],
    required this.createdAt,
  });

  // Check if record is editable (within 15 hours)
  bool get isEditable {
    final now = DateTime.now();
    return now.difference(createdAt).inHours < 15;
  }

  String get displayStatus => customStatus ?? status;

  factory LocationLogModel.fromJson(Map<String, dynamic> json) {
    return LocationLogModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      unitId: json['unitId'] ?? '',
      timestamp: parseDateOr(json['timestamp']),
      latitude: asDouble(json['latitude']) ?? 0.0,
      longitude: asDouble(json['longitude']) ?? 0.0,
      address: json['address'] ?? '',
      status: json['status'] ?? 'Travelling',
      customStatus: json['customStatus'],
      activityTitle: json['activityTitle'] ?? '',
      activityDescription: json['activityDescription'] ?? '',
      photoUrl: json['photoUrl'],
      isMocked: asBool(json['isMocked'], false),
      isEdited: asBool(json['isEdited'], false),
      editHistory: (json['editHistory'] as List<dynamic>?)
              ?.map((e) => EditHistoryEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      sharedWith: (json['sharedWith'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: parseDateOr(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'unitId': unitId,
      'timestamp': dateToJson(timestamp),
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': status,
      'customStatus': customStatus,
      'activityTitle': activityTitle,
      'activityDescription': activityDescription,
      'photoUrl': photoUrl,
      'isMocked': isMocked,
      'isEdited': isEdited,
      'editHistory': editHistory.map((e) => e.toJson()).toList(),
      'sharedWith': sharedWith,
      'createdAt': dateToJson(createdAt),
    };
  }

  LocationLogModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? unitId,
    DateTime? timestamp,
    double? latitude,
    double? longitude,
    String? address,
    String? status,
    String? customStatus,
    String? activityTitle,
    String? activityDescription,
    String? photoUrl,
    bool? isMocked,
    bool? isEdited,
    List<EditHistoryEntry>? editHistory,
    List<String>? sharedWith,
    DateTime? createdAt,
  }) {
    return LocationLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      unitId: unitId ?? this.unitId,
      timestamp: timestamp ?? this.timestamp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      status: status ?? this.status,
      customStatus: customStatus ?? this.customStatus,
      activityTitle: activityTitle ?? this.activityTitle,
      activityDescription: activityDescription ?? this.activityDescription,
      photoUrl: photoUrl ?? this.photoUrl,
      isMocked: isMocked ?? this.isMocked,
      isEdited: isEdited ?? this.isEdited,
      editHistory: editHistory ?? this.editHistory,
      sharedWith: sharedWith ?? this.sharedWith,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
