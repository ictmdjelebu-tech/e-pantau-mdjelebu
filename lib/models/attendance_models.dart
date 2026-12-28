// Attendance Models - Data structures for attendance tracking
//
// Architecture Decision:
// - Separated data models from UI and business logic
// - Pure Dart types (no backend dependencies)
// - Easy to serialize/deserialize with fromJson/toJson
// - Can be extended with additional fields as needed
// - Moved to lib/models for better organization

class AttendanceRecord {
  final String id;
  final String userId;
  final String userName;
  final DateTime checkInTime;
  DateTime? checkOutTime;
  final String? notes;
  final String status; // 'checked-in', 'checked-out'
  final bool isLate; // Whether check-in was after grace period

  AttendanceRecord({
    required this.id,
    required this.userId,
    required this.userName,
    required this.checkInTime,
    this.checkOutTime,
    this.notes,
    required this.status,
    this.isLate = false,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      checkInTime: DateTime.parse(json['checkInTime'] ?? DateTime.now().toIso8601String()),
      checkOutTime: json['checkOutTime'] != null 
          ? DateTime.parse(json['checkOutTime']) 
          : null,
      notes: json['notes'],
      status: json['status'] ?? 'checked-in',
      isLate: json['isLate'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'checkInTime': checkInTime.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
      'notes': notes,
      'status': status,
      'isLate': isLate,
    };
  }

  Duration get duration {
    if (checkOutTime == null) {
      return DateTime.now().difference(checkInTime);
    }
    return checkOutTime!.difference(checkInTime);
  }
}

// User model for admin view
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? role; // 'admin', 'employee'

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.role,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
    };
  }
}
