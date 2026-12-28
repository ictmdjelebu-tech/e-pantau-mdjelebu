// System Settings Model - System-wide configuration (Tetapan tab in the Sheet)

import '../utils/json_utils.dart';

class SystemSettings {
  final String id;
  final bool allowMockLocations;
  final int editWindowHours;
  final bool autoClockOut;
  final int checkinRadiusMeters;
  final bool checkinReminders;
  final bool checkoutReminders;
  final bool locationUpdateReminders;
  final String workStartTime;
  final int gracePeriodMinutes;
  // e-PANTAU
  final String defaultDueTime;
  final int reminderHoursBefore;
  final int generateDaysAhead;
  final int defaultSiteRadiusMeters;
  final bool emailNotifications;
  final DateTime updatedAt;

  SystemSettings({
    this.id = 'system_settings',
    this.allowMockLocations = false,
    this.editWindowHours = 15,
    this.autoClockOut = false,
    this.checkinRadiusMeters = 500,
    this.checkinReminders = true,
    this.checkoutReminders = true,
    this.locationUpdateReminders = false,
    this.workStartTime = '08:00',
    this.gracePeriodMinutes = 10,
    this.defaultDueTime = '17:00',
    this.reminderHoursBefore = 2,
    this.generateDaysAhead = 7,
    this.defaultSiteRadiusMeters = 200,
    this.emailNotifications = true,
    required this.updatedAt,
  });

  factory SystemSettings.fromJson(Map<String, dynamic> json) {
    return SystemSettings(
      id: json['id'] ?? 'system_settings',
      allowMockLocations: asBool(json['allowMockLocations']),
      editWindowHours: asInt(json['editWindowHours'], 15),
      autoClockOut: asBool(json['autoClockOut']),
      checkinRadiusMeters: asInt(json['checkinRadiusMeters'], 500),
      checkinReminders: asBool(json['checkinReminders'], true),
      checkoutReminders: asBool(json['checkoutReminders'], true),
      locationUpdateReminders: asBool(json['locationUpdateReminders']),
      workStartTime: json['workStartTime'] ?? '08:00',
      gracePeriodMinutes: asInt(json['gracePeriodMinutes'], 10),
      defaultDueTime: json['defaultDueTime'] ?? '17:00',
      reminderHoursBefore: asInt(json['reminderHoursBefore'], 2),
      generateDaysAhead: asInt(json['generateDaysAhead'], 7),
      defaultSiteRadiusMeters: asInt(json['defaultSiteRadiusMeters'], 200),
      emailNotifications: asBool(json['emailNotifications'], true),
      updatedAt: parseDateOr(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'allowMockLocations': allowMockLocations,
      'editWindowHours': editWindowHours,
      'autoClockOut': autoClockOut,
      'checkinRadiusMeters': checkinRadiusMeters,
      'checkinReminders': checkinReminders,
      'checkoutReminders': checkoutReminders,
      'locationUpdateReminders': locationUpdateReminders,
      'workStartTime': workStartTime,
      'gracePeriodMinutes': gracePeriodMinutes,
      'defaultDueTime': defaultDueTime,
      'reminderHoursBefore': reminderHoursBefore,
      'generateDaysAhead': generateDaysAhead,
      'defaultSiteRadiusMeters': defaultSiteRadiusMeters,
      'emailNotifications': emailNotifications,
      'updatedAt': dateToJson(updatedAt),
    };
  }
}
