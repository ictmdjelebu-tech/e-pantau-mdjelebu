// Attendance Settings - Configurable attendance rules and policies
//
// Architecture Decision:
// - Separates configuration from business logic
// - Allows admin to modify attendance policies without code changes
// - Supports flexible working hours with grace periods
// - Easy to extend with additional settings

import 'package:flutter/material.dart';

class AttendanceSettings {
  // Work Schedule Settings
  final TimeOfDay earliestClockIn; // Earliest allowed check-in time (07:30)
  final TimeOfDay latestClockIn; // Latest allowed check-in time (09:00)
  final TimeOfDay baseWorkStart; // Standard work start time (08:00)
  final TimeOfDay baseWorkEnd; // Standard work end time (17:00)
  final int requiredPresenceHours; // Total required presence hours (9)
  final int breakHours; // Break hours included in presence (1)

  // Grace Period Settings
  final int gracePeriodMinutes; // Grace period in minutes (10)

  // GPS Setting
  final String gpsSetting; // 'optional', 'required', 'disabled'

  // Selfie Setting
  final String selfieSetting; // 'optional', 'required', 'disabled'

  // Browser Access
  final bool browserAccessEnabled; // true/false

  // Mobile App Recommendation (informational only)
  final String mobileAppRecommendation; // Text recommendation

  // Auto Clock Out
  final bool autoClockOutEnabled; // true/false

  // Clock Reminders
  final bool clockRemindersEnabled; // true/false
  final bool morningReminderEnabled; // true/false
  final bool checkoutReminderEnabled; // true/false
  final bool hourlyWfhReminderEnabled; // true/false

  // Manual Edit (admin only)
  final bool manualEditEnabled; // true/false

  AttendanceSettings({
    required this.earliestClockIn,
    required this.latestClockIn,
    required this.baseWorkStart,
    required this.baseWorkEnd,
    required this.requiredPresenceHours,
    required this.breakHours,
    required this.gracePeriodMinutes,
    required this.gpsSetting,
    required this.selfieSetting,
    required this.browserAccessEnabled,
    required this.mobileAppRecommendation,
    required this.autoClockOutEnabled,
    required this.clockRemindersEnabled,
    required this.morningReminderEnabled,
    required this.checkoutReminderEnabled,
    required this.hourlyWfhReminderEnabled,
    required this.manualEditEnabled,
  });

  // Default settings based on user requirements
  factory AttendanceSettings.defaultSettings() {
    return AttendanceSettings(
      earliestClockIn: const TimeOfDay(hour: 7, minute: 30),
      latestClockIn: const TimeOfDay(hour: 9, minute: 0),
      baseWorkStart: const TimeOfDay(hour: 8, minute: 0),
      baseWorkEnd: const TimeOfDay(hour: 17, minute: 0),
      requiredPresenceHours: 9,
      breakHours: 1,
      gracePeriodMinutes: 10,
      gpsSetting: 'optional',
      selfieSetting: 'optional',
      browserAccessEnabled: true,
      mobileAppRecommendation: 'Untuk pengalaman terbaik, gunakan aplikasi mudah alih',
      autoClockOutEnabled: false,
      clockRemindersEnabled: true,
      morningReminderEnabled: true,
      checkoutReminderEnabled: true,
      hourlyWfhReminderEnabled: false,
      manualEditEnabled: true,
    );
  }

  // Calculate latest allowed check-in with grace period
  DateTime get latestClockInWithGrace {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      latestClockIn.hour,
      latestClockIn.minute + gracePeriodMinutes,
    );
  }

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'earliestClockIn': '${earliestClockIn.hour}:${earliestClockIn.minute}',
      'latestClockIn': '${latestClockIn.hour}:${latestClockIn.minute}',
      'baseWorkStart': '${baseWorkStart.hour}:${baseWorkStart.minute}',
      'baseWorkEnd': '${baseWorkEnd.hour}:${baseWorkEnd.minute}',
      'requiredPresenceHours': requiredPresenceHours,
      'breakHours': breakHours,
      'gracePeriodMinutes': gracePeriodMinutes,
      'gpsSetting': gpsSetting,
      'selfieSetting': selfieSetting,
      'browserAccessEnabled': browserAccessEnabled,
      'mobileAppRecommendation': mobileAppRecommendation,
      'autoClockOutEnabled': autoClockOutEnabled,
      'clockRemindersEnabled': clockRemindersEnabled,
      'morningReminderEnabled': morningReminderEnabled,
      'checkoutReminderEnabled': checkoutReminderEnabled,
      'hourlyWfhReminderEnabled': hourlyWfhReminderEnabled,
      'manualEditEnabled': manualEditEnabled,
    };
  }

  // Create from JSON with safe defaults for missing fields
  factory AttendanceSettings.fromJson(Map<String, dynamic> json) {
    return AttendanceSettings(
      earliestClockIn: json['earliestClockIn'] != null 
          ? _parseTimeOfDay(json['earliestClockIn'])
          : const TimeOfDay(hour: 7, minute: 30),
      latestClockIn: json['latestClockIn'] != null 
          ? _parseTimeOfDay(json['latestClockIn'])
          : const TimeOfDay(hour: 9, minute: 0),
      baseWorkStart: json['baseWorkStart'] != null 
          ? _parseTimeOfDay(json['baseWorkStart'])
          : const TimeOfDay(hour: 8, minute: 0),
      baseWorkEnd: json['baseWorkEnd'] != null 
          ? _parseTimeOfDay(json['baseWorkEnd'])
          : const TimeOfDay(hour: 17, minute: 0),
      requiredPresenceHours: (json['requiredPresenceHours'] as int?) ?? 9,
      breakHours: (json['breakHours'] as int?) ?? 1,
      gracePeriodMinutes: (json['gracePeriodMinutes'] as int?) ?? 10,
      gpsSetting: (json['gpsSetting'] as String?) ?? 'optional',
      selfieSetting: (json['selfieSetting'] as String?) ?? 'optional',
      browserAccessEnabled: (json['browserAccessEnabled'] as bool?) ?? true,
      mobileAppRecommendation: (json['mobileAppRecommendation'] as String?) ?? 'Untuk pengalaman terbaik, gunakan aplikasi mudah alih',
      autoClockOutEnabled: (json['autoClockOutEnabled'] as bool?) ?? false,
      clockRemindersEnabled: (json['clockRemindersEnabled'] as bool?) ?? true,
      morningReminderEnabled: (json['morningReminderEnabled'] as bool?) ?? true,
      checkoutReminderEnabled: (json['checkoutReminderEnabled'] as bool?) ?? true,
      hourlyWfhReminderEnabled: (json['hourlyWfhReminderEnabled'] as bool?) ?? false,
      manualEditEnabled: (json['manualEditEnabled'] as bool?) ?? true,
    );
  }

  static TimeOfDay _parseTimeOfDay(String timeString) {
    final parts = timeString.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  // Create a copy with modified fields
  AttendanceSettings copyWith({
    TimeOfDay? earliestClockIn,
    TimeOfDay? latestClockIn,
    TimeOfDay? baseWorkStart,
    TimeOfDay? baseWorkEnd,
    int? requiredPresenceHours,
    int? breakHours,
    int? gracePeriodMinutes,
    String? gpsSetting,
    String? selfieSetting,
    bool? browserAccessEnabled,
    String? mobileAppRecommendation,
    bool? autoClockOutEnabled,
    bool? clockRemindersEnabled,
    bool? morningReminderEnabled,
    bool? checkoutReminderEnabled,
    bool? hourlyWfhReminderEnabled,
    bool? manualEditEnabled,
  }) {
    return AttendanceSettings(
      earliestClockIn: earliestClockIn ?? this.earliestClockIn,
      latestClockIn: latestClockIn ?? this.latestClockIn,
      baseWorkStart: baseWorkStart ?? this.baseWorkStart,
      baseWorkEnd: baseWorkEnd ?? this.baseWorkEnd,
      requiredPresenceHours: requiredPresenceHours ?? this.requiredPresenceHours,
      breakHours: breakHours ?? this.breakHours,
      gracePeriodMinutes: gracePeriodMinutes ?? this.gracePeriodMinutes,
      gpsSetting: gpsSetting ?? this.gpsSetting,
      selfieSetting: selfieSetting ?? this.selfieSetting,
      browserAccessEnabled: browserAccessEnabled ?? this.browserAccessEnabled,
      mobileAppRecommendation: mobileAppRecommendation ?? this.mobileAppRecommendation,
      autoClockOutEnabled: autoClockOutEnabled ?? this.autoClockOutEnabled,
      clockRemindersEnabled: clockRemindersEnabled ?? this.clockRemindersEnabled,
      morningReminderEnabled: morningReminderEnabled ?? this.morningReminderEnabled,
      checkoutReminderEnabled: checkoutReminderEnabled ?? this.checkoutReminderEnabled,
      hourlyWfhReminderEnabled: hourlyWfhReminderEnabled ?? this.hourlyWfhReminderEnabled,
      manualEditEnabled: manualEditEnabled ?? this.manualEditEnabled,
    );
  }
}
