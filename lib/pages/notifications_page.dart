// Notifications Page - notification list; tapping opens the related task, issue list or map.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../theme/clay_theme.dart';
import '../providers/providers.dart';
import '../utils/time_helpers.dart';
import '../widgets/clay_card.dart';
import '../widgets/common_widgets.dart';
import '../widgets/epantau_widgets.dart';
import 'admin/admin_live_map_page.dart';
import 'head_of_unit/live_map_page.dart';
import 'monitoring/issues_page.dart';
import 'monitoring/task_detail_page.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationState = ref.watch(notificationProvider);

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Notifikasi'),
          actions: [
            TextButton.icon(
              onPressed: () => ref.read(notificationProvider.notifier).markAllAsRead(),
              icon: const Icon(Icons.done_all, color: ClayColors.primaryAccent),
              label: Text('Tanda semua dibaca', style: ClayTypography.bodySmall.copyWith(color: ClayColors.primaryAccent)),
            ),
          ],
        ),
        body: notificationState.isLoading && notificationState.notifications.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : notificationState.notifications.isEmpty
                ? const EmptyMessage(icon: Icons.notifications_none, message: 'Tiada notifikasi.')
                : RefreshIndicator(
                    onRefresh: () => ref.read(notificationProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: notificationState.notifications.length,
                      itemBuilder: (context, index) => _NotificationCard(notification: notificationState.notifications[index]),
                    ),
                  ),
      ),
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  final NotificationModel notification;

  const _NotificationCard({required this.notification});

  void _open(BuildContext context, WidgetRef ref) {
    final user = ref.read(currentUserProvider);
    Widget? page;
    switch (notification.target) {
      case NotificationTarget.task:
        page = TaskDetailPage(taskId: notification.relatedId!);
        break;
      case NotificationTarget.issues:
        page = const IssuesPage(standalone: true);
        break;
      case NotificationTarget.liveMap:
        page = BackgroundImage(child: (user?.seesAllUnits ?? false) ? const AdminLiveMapPage() : const LiveMapPage());
        break;
      case NotificationTarget.none:
        page = null;
    }
    if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notification;
    final isLateNotice = n.type == NotificationType.taskLate;

    return ClayCard(
      color: n.isRead ? ClayColors.cardSurface : (isLateNotice ? StatusColors.redBg : ClayColors.iconBackground),
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () {
        ref.read(notificationProvider.notifier).markAsRead(n.id);
        _open(context, ref);
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: n.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(n.icon, color: n.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(n.title, style: ClayTypography.cardTitle.copyWith(fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w700)),
                    ),
                    if (n.isNavigable) const Icon(Icons.chevron_right, size: 18, color: ClayColors.textSecondary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(n.body, style: ClayTypography.bodySmall),
                const SizedBox(height: 6),
                Text('${formatAgo(n.createdAt)} • ${formatDateTime(n.createdAt)}', style: ClayTypography.metadata),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
