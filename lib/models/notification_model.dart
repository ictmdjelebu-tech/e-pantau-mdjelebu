// Notification Model - In-app notifications for e-PANTAU MDJ

import 'package:flutter/material.dart';
import '../utils/json_utils.dart';

enum NotificationType {
  checkInReminder,
  checkOutReminder,
  locationReminder,
  taskAssigned,
  taskCompleted,
  taskDue,
  taskLate,
  issueReported,
  issueUpdated,
  officerCheckIn,
  officerCheckOut,
  officerLocation,
  announcement,
}

enum NotificationChannel { email, inApp }

/// Where tapping a notification should take the user.
enum NotificationTarget { task, issues, liveMap, none }

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final String? relatedId;
  final bool isRead;
  final DateTime? readAt;
  final NotificationChannel sentVia;
  final DateTime? sentAt;
  final bool isPrivate; // Private notifications (e.g., direct location requests)
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    this.isRead = false,
    this.readAt,
    this.sentVia = NotificationChannel.inApp,
    this.sentAt,
    this.isPrivate = false,
    required this.createdAt,
  });

  IconData get icon {
    switch (type) {
      case NotificationType.checkInReminder:
      case NotificationType.officerCheckIn:
        return Icons.login;
      case NotificationType.checkOutReminder:
      case NotificationType.officerCheckOut:
        return Icons.logout;
      case NotificationType.locationReminder:
      case NotificationType.officerLocation:
        return Icons.location_on;
      case NotificationType.taskAssigned:
        return Icons.assignment;
      case NotificationType.taskCompleted:
        return Icons.assignment_turned_in;
      case NotificationType.taskDue:
        return Icons.timer;
      case NotificationType.taskLate:
        return Icons.warning_amber_rounded;
      case NotificationType.issueReported:
        return Icons.report_problem_outlined;
      case NotificationType.issueUpdated:
        return Icons.build_circle_outlined;
      case NotificationType.announcement:
        return Icons.campaign;
    }
  }

  Color get color {
    switch (type) {
      case NotificationType.checkInReminder:
      case NotificationType.officerCheckIn:
      case NotificationType.taskCompleted:
        return const Color(0xFF2E7D32);
      case NotificationType.checkOutReminder:
      case NotificationType.officerCheckOut:
      case NotificationType.taskDue:
      case NotificationType.issueReported:
        return const Color(0xFFB26A00);
      case NotificationType.locationReminder:
      case NotificationType.officerLocation:
      case NotificationType.issueUpdated:
        return Colors.blue;
      case NotificationType.taskAssigned:
        return Colors.purple;
      case NotificationType.taskLate:
        return const Color(0xFFC62828);
      case NotificationType.announcement:
        return Colors.teal;
    }
  }

  NotificationTarget get target {
    switch (type) {
      case NotificationType.taskAssigned:
      case NotificationType.taskCompleted:
      case NotificationType.taskDue:
      case NotificationType.taskLate:
      case NotificationType.locationReminder:
        return relatedId == null ? NotificationTarget.none : NotificationTarget.task;
      case NotificationType.issueReported:
      case NotificationType.issueUpdated:
        return NotificationTarget.issues;
      case NotificationType.officerCheckIn:
      case NotificationType.officerCheckOut:
      case NotificationType.officerLocation:
        return NotificationTarget.liveMap;
      default:
        return NotificationTarget.none;
    }
  }

  bool get isNavigable => target != NotificationTarget.none;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      type: NotificationType.values.firstWhere((t) => t.name == json['type'], orElse: () => NotificationType.announcement),
      relatedId: asString(json['relatedId']),
      isRead: asBool(json['isRead']),
      readAt: parseDate(json['readAt']),
      sentVia: json['sentVia'] == 'email' ? NotificationChannel.email : NotificationChannel.inApp,
      sentAt: parseDate(json['sentAt']),
      isPrivate: asBool(json['isPrivate']),
      createdAt: parseDateOr(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'relatedId': relatedId,
      'isRead': isRead,
      'readAt': dateToJson(readAt),
      'sentVia': sentVia.name,
      'sentAt': dateToJson(sentAt),
      'isPrivate': isPrivate,
      'createdAt': dateToJson(createdAt),
    };
  }

  NotificationModel copyWith({bool? isRead, DateTime? readAt}) {
    return NotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      relatedId: relatedId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      sentVia: sentVia,
      sentAt: sentAt,
      isPrivate: isPrivate,
      createdAt: createdAt,
    );
  }
}
