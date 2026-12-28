// Activity Model - Custom activity types and statuses for e-PANTAU MDJ

import '../utils/json_utils.dart';
import 'package:flutter/material.dart';

class ActivityModel {
  final String id;
  final String? unitId; // null for global presets
  final String name;
  final String icon;
  final String color;
  final bool isDefault;
  final bool isActive;
  final String? createdBy;
  final DateTime createdAt;

  ActivityModel({
    required this.id,
    this.unitId,
    required this.name,
    required this.icon,
    required this.color,
    this.isDefault = false,
    this.isActive = true,
    this.createdBy,
    required this.createdAt,
  });

  Color get colorValue {
    return Color(int.parse(color.replaceFirst('#', '0xFF')));
  }

  // Predefined activity presets
  static List<ActivityModel> get defaultPresets {
    return [
      ActivityModel(
        id: 'travelling',
        name: 'Dalam Perjalanan',
        icon: 'directions_car',
        color: '#2196F3',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'inspection',
        name: 'Pemeriksaan',
        icon: 'search',
        color: '#FF9800',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'meeting',
        name: 'Mesyuarat',
        icon: 'groups',
        color: '#9C27B0',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'site_visit',
        name: 'Lawatan Tapak',
        icon: 'construction',
        color: '#795548',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'training',
        name: 'Latihan',
        icon: 'school',
        color: '#4CAF50',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'break',
        name: 'Rehat',
        icon: 'coffee',
        color: '#00BCD4',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
      ActivityModel(
        id: 'completed',
        name: 'Selesai',
        icon: 'check_circle',
        color: '#4CAF50',
        isDefault: true,
        createdAt: DateTime.now(),
      ),
    ];
  }

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    return ActivityModel(
      id: json['id'] ?? '',
      unitId: json['unitId'],
      name: json['name'] ?? '',
      icon: json['icon'] ?? 'help',
      color: json['color'] ?? '#757575',
      isDefault: asBool(json['isDefault'], false),
      isActive: asBool(json['isActive'], true),
      createdBy: json['createdBy'],
      createdAt: parseDateOr(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'unitId': unitId,
      'name': name,
      'icon': icon,
      'color': color,
      'isDefault': isDefault,
      'isActive': isActive,
      'createdBy': createdBy,
      'createdAt': dateToJson(createdAt),
    };
  }

  ActivityModel copyWith({
    String? id,
    String? unitId,
    String? name,
    String? icon,
    String? color,
    bool? isDefault,
    bool? isActive,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return ActivityModel(
      id: id ?? this.id,
      unitId: unitId ?? this.unitId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
