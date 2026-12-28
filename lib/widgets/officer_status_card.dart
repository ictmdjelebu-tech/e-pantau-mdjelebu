// Officer Status Card - one team member: name, duty status, check-in place, quick actions.

import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import '../models/models.dart';
import 'clay_avatar.dart';
import 'epantau_widgets.dart' show StatusPill, StatusColors;

class OfficerStatusCard extends StatelessWidget {
  final UserModel officer;

  /// True when the officer has checked in today and not yet checked out.
  final bool isOnline;
  final String? currentLocation;
  final String? nearLocation;
  final VoidCallback? onRequestLocation;
  final VoidCallback? onAssignTask;

  const OfficerStatusCard({
    super.key,
    required this.officer,
    required this.isOnline,
    this.currentLocation,
    this.nearLocation,
    this.onRequestLocation,
    this.onAssignTask,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: ClayColors.cardSurface,
        borderRadius: BorderRadius.circular(ClayRadius.card),
        border: Border.all(color: ClayColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClayAvatar(
                name: officer.name,
                size: 44,
                backgroundColor: isOnline ? StatusColors.greenBg : ClayColors.iconBackground,
                textColor: isOnline ? StatusColors.green : ClayColors.badgeText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(officer.name, style: ClayTypography.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(officer.designation ?? 'Pegawai', style: ClayTypography.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: isOnline ? 'Bertugas' : 'Tidak bertugas',
                color: isOnline ? StatusColors.green : StatusColors.grey,
                background: isOnline ? StatusColors.greenBg : StatusColors.greyBg,
                icon: isOnline ? Icons.circle : Icons.circle_outlined,
                dense: true,
              ),
            ],
          ),
          if (currentLocation != null && currentLocation!.isNotEmpty) ...[
            const SizedBox(height: 10),
            _infoRow(Icons.location_on_outlined, 'Daftar masuk di $currentLocation'),
          ],
          if (nearLocation != null) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.near_me_outlined, 'Berhampiran $nearLocation'),
          ],
          if (onRequestLocation != null || onAssignTask != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onRequestLocation != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRequestLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('Minta Lokasi', overflow: TextOverflow.ellipsis),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                    ),
                  ),
                if (onRequestLocation != null && onAssignTask != null) const SizedBox(width: 8),
                if (onAssignTask != null)
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onAssignTask,
                      icon: const Icon(Icons.assignment_outlined, size: 18),
                      label: const Text('Beri Tugasan', overflow: TextOverflow.ellipsis),
                      style: FilledButton.styleFrom(
                        backgroundColor: ClayColors.iconBackground,
                        foregroundColor: ClayColors.badgeText,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: ClayColors.textMuted),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: ClayTypography.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      );
}
