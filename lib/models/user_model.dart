// User Model - User profile with role-based access for e-PANTAU MDJ

import '../utils/json_utils.dart';

enum UserRole { admin, ydp, headOfUnit, officer }

class UserLocation {
  final double latitude;
  final double longitude;
  final String address;
  final DateTime timestamp;
  final bool isMocked;

  UserLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.timestamp,
    this.isMocked = false,
  });

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      latitude: asDouble(json['latitude']) ?? 0.0,
      longitude: asDouble(json['longitude']) ?? 0.0,
      address: json['address'] ?? '',
      timestamp: parseDateOr(json['timestamp']),
      isMocked: asBool(json['isMocked']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': dateToJson(timestamp),
      'isMocked': isMocked,
    };
  }
}

class UserModel {
  final String id;
  final String email;
  final String name;
  final String? phoneNumber;
  final UserRole role;
  final String? unitId;
  final String? employeeId;
  final String? designation;
  final String? photoUrl;
  final bool isActive;
  final UserLocation? lastLocation;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.phoneNumber,
    required this.role,
    this.unitId,
    this.employeeId,
    this.designation,
    this.photoUrl,
    this.isActive = true,
    this.lastLocation,
    this.mustChangePassword = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final bool mustChangePassword;

  bool get isAdmin => role == UserRole.admin;
  bool get isYdp => role == UserRole.ydp;
  bool get isHeadOfUnit => role == UserRole.headOfUnit;
  bool get isOfficer => role == UserRole.officer;

  /// Admin, YDP and heads of department can assign and monitor tasks.
  bool get isManager => isAdmin || isYdp || isHeadOfUnit;

  /// Admin and YDP see every department.
  bool get seesAllUnits => isAdmin || isYdp;

  String get roleDisplayName {
    switch (role) {
      case UserRole.admin:
        return 'Pentadbir Sistem';
      case UserRole.ydp:
        return 'Yang Dipertua (YDP)';
      case UserRole.headOfUnit:
        return 'Ketua Jabatan';
      case UserRole.officer:
        return 'Pegawai';
    }
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'],
      role: _parseRole(json['role']),
      unitId: json['unitId'],
      employeeId: json['employeeId'],
      designation: json['designation'],
      photoUrl: json['photoUrl'],
      isActive: asBool(json['isActive'], true),
      mustChangePassword: asBool(json['mustChangePassword']),
      lastLocation: json['lastLocation'] != null
          ? UserLocation.fromJson(asMap(json['lastLocation']))
          : null,
      createdAt: parseDateOr(json['createdAt']),
      updatedAt: parseDateOr(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phoneNumber': phoneNumber,
      'role': roleToString(role),
      'unitId': unitId,
      'employeeId': employeeId,
      'designation': designation,
      'photoUrl': photoUrl,
      'isActive': isActive,
      'lastLocation': lastLocation?.toJson(),
      'mustChangePassword': mustChangePassword,
      'createdAt': dateToJson(createdAt),
      'updatedAt': dateToJson(updatedAt),
    };
  }

  static String roleToString(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'admin';
      case UserRole.ydp:
        return 'ydp';
      case UserRole.headOfUnit:
        return 'head_of_unit';
      case UserRole.officer:
        return 'officer';
    }
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? phoneNumber,
    UserRole? role,
    String? unitId,
    String? employeeId,
    String? designation,
    String? photoUrl,
    bool? isActive,
    UserLocation? lastLocation,
    bool? mustChangePassword,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      unitId: unitId ?? this.unitId,
      employeeId: employeeId ?? this.employeeId,
      designation: designation ?? this.designation,
      photoUrl: photoUrl ?? this.photoUrl,
      isActive: isActive ?? this.isActive,
      lastLocation: lastLocation ?? this.lastLocation,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static UserRole _parseRole(String? role) {
    switch (role) {
      case 'admin':
        return UserRole.admin;
      case 'ydp':
        return UserRole.ydp;
      case 'head_of_unit':
        return UserRole.headOfUnit;
      case 'officer':
      default:
        return UserRole.officer;
    }
  }
}
