// Profile Page - User profile, change password and logout

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/clay_theme.dart';
import '../providers/providers.dart';
import '../widgets/clay_card.dart';
import '../widgets/clay_button.dart';
import '../widgets/clay_avatar.dart';
import '../widgets/common_widgets.dart';
import '../widgets/epantau_widgets.dart';
import 'auth/change_password_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final units = ref.watch(allUnitsProvider);
    final unitName = units.where((u) => u.id == user?.unitId).firstOrNull?.name;

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Profil')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      ClayAvatar(name: user?.name, size: 96, backgroundColor: ClayColors.primaryAccent),
                      const SizedBox(height: 16),
                      Text(user?.name ?? '', style: ClayTypography.pageTitle),
                      Text(user?.email ?? '', style: ClayTypography.body),
                      const SizedBox(height: 12),
                      if (user != null)
                        StatusPill(label: user.roleDisplayName, color: ClayColors.secondaryAccent, background: ClayColors.badgeBackground),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                _detail(Icons.badge, 'No. Pekerja', user?.employeeId ?? '-'),
                _detail(Icons.work, 'Jawatan', user?.designation ?? '-'),
                _detail(Icons.phone, 'No. Telefon', user?.phoneNumber ?? '-'),
                _detail(Icons.apartment, 'Jabatan', unitName ?? (user?.seesAllUnits ?? false ? 'Semua jabatan' : '-')),
                const SizedBox(height: 20),
                ClayButton(
                  text: 'Tukar Kata Laluan',
                  icon: Icons.lock_reset,
                  color: ClayColors.secondaryAccent,
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordPage())),
                ),
                const SizedBox(height: 12),
                ClayButton(
                  text: 'Log Keluar',
                  icon: Icons.logout,
                  color: ClayColors.primaryAccent,
                  onPressed: () async {
                    final confirmed = await showConfirmationDialog(
                      context,
                      title: 'Log keluar?',
                      message: 'Anda perlu log masuk semula untuk menggunakan e-PANTAU.',
                      confirmText: 'Log keluar',
                      cancelText: 'Batal',
                    );
                    if (!confirmed) return;
                    if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                    await ref.read(authProvider.notifier).signOut();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detail(IconData icon, String label, String value) {
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: ClayColors.primaryAccent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: ClayTypography.bodySmall),
                Text(value, style: ClayTypography.cardTitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
