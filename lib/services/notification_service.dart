// Notification Service - in-app notifications via the e-PANTAU API.
// There is no push channel with Google Sheets, so the app polls (see NotificationNotifier).

import '../models/models.dart';
import 'api_client.dart';

class NotificationService {
  final ApiClient _api;

  NotificationService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  // Notifications for the signed-in user
  Future<List<NotificationModel>> getUserNotifications(String userId, {int limit = 50}) async {
    return mapList(await _api.call('notifications.list', {'limit': limit}), NotificationModel.fromJson);
  }

  Future<List<NotificationModel>> getUnreadNotifications(String userId) async {
    return (await getUserNotifications(userId)).where((n) => !n.isRead).toList();
  }

  // Send to another user (Admin / YDP / Ketua Jabatan)
  Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    String? relatedId,
  }) async {
    await sendToMany(userIds: [userId], title: title, body: body, type: type, relatedId: relatedId);
  }

  Future<void> sendToMany({
    required List<String> userIds,
    required String title,
    required String body,
    required NotificationType type,
    String? relatedId,
  }) async {
    await _api.call('notifications.send', {
      'userIds': userIds,
      'title': title,
      'body': body,
      'type': type.name,
      'relatedId': relatedId,
    });
  }

  Future<void> markAsRead(String notificationId) async {
    await _api.call('notifications.markRead', {'id': notificationId});
  }

  Future<void> markAllAsRead(String userId) async {
    await _api.call('notifications.markAllRead');
  }

  Future<void> deleteNotification(String notificationId) async {
    await _api.call('notifications.delete', {'id': notificationId});
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      return (await getUnreadNotifications(userId)).length;
    } catch (_) {
      return 0;
    }
  }
}
