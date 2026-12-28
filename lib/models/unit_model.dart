// Unit Model - Organizational units for e-PANTAU MDJ

import '../utils/json_utils.dart';

class UnitLocation {
  final String address;
  final double latitude;
  final double longitude;

  UnitLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  factory UnitLocation.fromJson(Map<String, dynamic> json) {
    return UnitLocation(
      address: json['address'] ?? '',
      latitude: asDouble(json['latitude']) ?? 0.0,
      longitude: asDouble(json['longitude']) ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class UnitModel {
  final String id;
  final String name;
  final String code;
  final String? description;
  final String? headOfUnitId;
  final UnitLocation? location;
  final bool isActive;
  final int officerCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  UnitModel({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    this.headOfUnitId,
    this.location,
    this.isActive = true,
    this.officerCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    return UnitModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      description: json['description'],
      headOfUnitId: json['headOfUnitId'],
      location: json['location'] != null
          ? UnitLocation.fromJson(json['location'])
          : null,
      isActive: asBool(json['isActive'], true),
      officerCount: asInt(json['officerCount'], 0),
      createdAt: parseDateOr(json['createdAt']),
      updatedAt: parseDateOr(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'description': description,
      'headOfUnitId': headOfUnitId,
      'location': location?.toJson(),
      'isActive': isActive,
      'officerCount': officerCount,
      'createdAt': dateToJson(createdAt),
      'updatedAt': dateToJson(updatedAt),
    };
  }

  UnitModel copyWith({
    String? id,
    String? name,
    String? code,
    String? description,
    String? headOfUnitId,
    UnitLocation? location,
    bool? isActive,
    int? officerCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UnitModel(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      headOfUnitId: headOfUnitId ?? this.headOfUnitId,
      location: location ?? this.location,
      isActive: isActive ?? this.isActive,
      officerCount: officerCount ?? this.officerCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
