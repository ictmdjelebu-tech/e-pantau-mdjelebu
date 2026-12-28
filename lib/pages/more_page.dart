// More Page ("Lagi") - secondary features kept from the original app
// (live map, attendance, reports, check-in) plus profile and notifications.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../providers/providers.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_card.dart';
import '../widgets/common_widgets.dart';
import 'notifications_page.dart';
import 'profile_page.dart';

class MoreItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final WidgetBuilder builder;

  /// Pages built as shell tabs have a transparent Scaffold and need the background.
  final bool needsBackground;

  const MoreItem({required this.icon, required this.title, this.subtitle, required this.builder, this.needsBackground = true});
}

class MorePage extends ConsumerWidget {
  final List<MoreItem> items;
  final String title;

  const MorePage({super.key, required this.items, this.title = 'Lagi'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final unread = ref.watch(unreadCountProvider);
    final all = [
      ...items,
      MoreItem(
        icon: Icons.notifications_outlined,
        title: unread > 0 ? 'Notifikasi ($unread baharu)' : 'Notifikasi',
        builder: (_) => const NotificationsPage(),
        needsBackground: false,
      ),
      MoreItem(icon: Icons.person_outline, title: 'Profil & Kata Laluan', builder: (_) => const ProfilePage(), needsBackground: false),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          ClayCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: ClayColors.iconBackground,
                  child: Text((user?.name.isNotEmpty ?? false) ? user!.name[0] : '?',
                      style: const TextStyle(color: ClayColors.primaryAccent, fontWeight: FontWeight.w700, fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '', style: ClayTypography.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                      Text(user?.roleDisplayName ?? '', style: ClayTypography.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ...all.map((item) => ClayCard(
                margin: const EdgeInsets.only(bottom: 8),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (c) => item.needsBackground ? BackgroundImage(child: item.builder(c)) : item.builder(c)),
                ),
                child: Row(
                  children: [
                    Icon(item.icon, color: ClayColors.primaryAccent),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: ClayTypography.cardTitle),
                          if (item.subtitle != null) Text(item.subtitle!, style: ClayTypography.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: ClayColors.textMuted),
                  ],
                ),
              )),
          const SizedBox(height: 8),
          ClayCard(
            margin: const EdgeInsets.only(bottom: 8),
            onTap: () async {
              final ok = await showConfirmationDialog(context,
                  title: 'Log keluar?', message: 'Anda perlu log masuk semula untuk menggunakan e-PANTAU.', confirmText: 'Log keluar', cancelText: 'Batal');
              if (ok) ref.read(authProvider.notifier).signOut();
            },
            child: const Row(
              children: [
                Icon(Icons.logout, color: ClayColors.clayRed),
                SizedBox(width: 14),
                Expanded(child: Text('Log Keluar', style: TextStyle(color: ClayColors.clayRed, fontWeight: FontWeight.w600, fontSize: 15))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('${AppConfig.appName} v${AppConfig.appVersion}\n${AppConfig.organisation}',
              textAlign: TextAlign.center, style: ClayTypography.metadata.copyWith(color: ClayColors.textMuted)),
        ],
      ),
    );
  }
}
