// Notification Provider - Riverpod state management for notifications

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import 'auth_provider.dart';

// Notification state
class NotificationState {
  final List<NotificationModel> notifications;
  final int unreadCount;
  final bool isLoading;
  final String? error;

  const NotificationState({
    this.notifications = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.error,
  });

  NotificationState copyWith({
    List<NotificationModel>? notifications,
    int? unreadCount,
    bool? isLoading,
    String? error,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<NotificationModel> get unreadNotifications =>
      notifications.where((n) => !n.isRead).toList();

  List<NotificationModel> get readNotifications =>
      notifications.where((n) => n.isRead).toList();
}

// Notification notifier
class NotificationNotifier extends StateNotifier<NotificationState> {
  final NotificationService _notificationService;
  final String? _userId;

  Timer? _poll;

  NotificationNotifier(this._notificationService, this._userId)
      : super(const NotificationState()) {
    if (_userId != null) {
      _init();
      // Google Sheets has no push channel, so check for new notifications periodically.
      _poll = Timer.periodic(AppConfig.notificationPollInterval, (_) => _silentRefresh());
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _silentRefresh() async {
    try {
      await _loadNotifications();
    } catch (_) {
      // Offline or server busy - try again on the next tick.
    }
  }

  Future<void> _init() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      await _loadNotifications();
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> _loadNotifications() async {
    if (_userId == null) return;
    final notifications = await _notificationService.getUserNotifications(_userId!);
    final unreadCount = notifications.where((n) => !n.isRead).length;
    if (!mounted) return;
    state = state.copyWith(
      notifications: notifications,
      unreadCount: unreadCount,
    );
  }

  Future<void> markAsRead(String notificationId) async {
    final target = state.notifications.where((n) => n.id == notificationId);
    if (target.isEmpty || target.first.isRead) return;
    // Update locally first so the badge reacts immediately.
    state = state.copyWith(
      notifications: state.notifications.map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n).toList(),
      unreadCount: (state.unreadCount - 1).clamp(0, 1 << 30),
    );
    try {
      await _notificationService.markAsRead(notificationId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> markAllAsRead() async {
    if (_userId == null) return;
    try {
      await _notificationService.markAllAsRead(_userId!);
      await _loadNotifications();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);
      await _loadNotifications();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    try {
      await _loadNotifications();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  // For Head of Unit / Admin to send notifications
  Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    String? relatedId,
  }) async {
    try {
      await _notificationService.createNotification(
        userId: userId,
        title: title,
        body: body,
        type: type,
        relatedId: relatedId,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  // Send notification to multiple users (e.g., unit-wide reminder)
  Future<void> sendBulkNotification({
    required List<String> userIds,
    required String title,
    required String body,
    required NotificationType type,
  }) async {
    try {
      await _notificationService.sendToMany(userIds: userIds, title: title, body: body, type: type);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

// Providers
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationProvider = StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  final service = ref.watch(notificationServiceProvider);
  final userId = ref.watch(currentUserProvider)?.id;
  return NotificationNotifier(service, userId);
});

// Convenience providers
final userNotificationsProvider = Provider<List<NotificationModel>>((ref) {
  return ref.watch(notificationProvider).notifications;
});

final unreadNotificationsProvider = Provider<List<NotificationModel>>((ref) {
  return ref.watch(notificationProvider).unreadNotifications;
});

final unreadCountProvider = Provider<int>((ref) {
  return ref.watch(notificationProvider).unreadCount;
});

// Shell navigation index provider - used to navigate shells from notifications page
// -1 means no pending navigation
final shellNavigationIndexProvider = StateProvider<int>((ref) => -1);
