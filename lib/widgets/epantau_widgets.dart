// e-PANTAU Widgets - status colours (HIJAU / KUNING / MERAH), task tiles,
// KPI tiles and photo thumbnails shared by the officer, head-of-department and YDP views.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../theme/clay_theme.dart';
import '../utils/time_helpers.dart';
import 'clay_card.dart';
import 'motion.dart';

/// Traffic-light colours from the e-PANTAU proposal.
class StatusColors {
  // Every foreground/background pair below is >= 4.5:1 (WCAG AA for small text).
  static const Color green = Color(0xFF15803D); // SELESAI
  static const Color greenBg = Color(0xFFDCFCE7);
  static const Color yellow = Color(0xFF92400E); // BELUM SELESAI (text-safe amber)
  static const Color yellowBg = Color(0xFFFEF3C7);
  static const Color red = Color(0xFFB91C1C); // LEWAT
  static const Color redBg = Color(0xFFFEE2E2);
  static const Color orange = Color(0xFFC2410C); // SELESAI LEWAT
  static const Color orangeBg = Color(0xFFFFEDD5);
  static const Color grey = Color(0xFF475569);
  static const Color greyBg = Color(0xFFF1F5F9);
  static const Color blue = Color(0xFF4338CA); // AKAN DATANG (indigo, distinct from action blue)
  static const Color blueBg = Color(0xFFE0E7FF);

  static Color of(MonitorBucket b) {
    switch (b) {
      case MonitorBucket.onTime:
        return green;
      case MonitorBucket.completedLate:
        return orange;
      case MonitorBucket.pending:
        return yellow;
      case MonitorBucket.late:
        return red;
      case MonitorBucket.cancelled:
        return grey;
      case MonitorBucket.upcoming:
        return blue;
    }
  }

  static Color bgOf(MonitorBucket b) {
    switch (b) {
      case MonitorBucket.onTime:
        return greenBg;
      case MonitorBucket.completedLate:
        return orangeBg;
      case MonitorBucket.pending:
        return yellowBg;
      case MonitorBucket.late:
        return redBg;
      case MonitorBucket.cancelled:
        return greyBg;
      case MonitorBucket.upcoming:
        return blueBg;
    }
  }

  static Color issue(IssueStatus s) {
    switch (s) {
      case IssueStatus.open:
        return red;
      case IssueStatus.inProgress:
        return yellow;
      case IssueStatus.resolved:
        return green;
    }
  }

  static Color severity(IssueSeverity s) {
    switch (s) {
      case IssueSeverity.high:
        return red;
      case IssueSeverity.medium:
        return orange;
      case IssueSeverity.low:
        return grey;
    }
  }
}

IconData bucketIcon(MonitorBucket b) {
  switch (b) {
    case MonitorBucket.onTime:
      return Icons.check_circle;
    case MonitorBucket.completedLate:
      return Icons.history_toggle_off;
    case MonitorBucket.pending:
      return Icons.schedule;
    case MonitorBucket.late:
      return Icons.error;
    case MonitorBucket.cancelled:
      return Icons.block;
    case MonitorBucket.upcoming:
      return Icons.event;
  }
}

/// Coloured pill with the e-PANTAU status label.
class TaskStatusPill extends StatelessWidget {
  final TaskModel task;
  final bool dense;

  const TaskStatusPill({super.key, required this.task, this.dense = false});

  @override
  Widget build(BuildContext context) {
    final b = task.bucket;
    return StatusPill(
      label: task.statusDisplayName,
      color: StatusColors.of(b),
      background: StatusColors.bgOf(b),
      icon: bucketIcon(b),
      dense: dense,
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final IconData? icon;
  final bool dense;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(ClayRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: dense ? 13 : 15, color: color),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row in a task list: status icon tile, title, place, officer, deadline and tags.
class TaskTile extends StatelessWidget {
  final TaskModel task;
  final VoidCallback? onTap;
  final bool showOfficer;
  final Widget? trailing;

  const TaskTile({super.key, required this.task, this.onTap, this.showOfficer = false, this.trailing});

  @override
  Widget build(BuildContext context) {
    final b = task.bucket;
    final color = StatusColors.of(b);
    final showDeadline = task.isOpen && task.hasStarted && task.dueDate != null;
    return ClayCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      semanticLabel: '${task.title}, ${task.statusDisplayName}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusIconTile(color: color, background: StatusColors.bgOf(b), icon: bucketIcon(b)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, style: ClayTypography.cardTitle),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    if (task.placeLabel.isNotEmpty) _meta(Icons.place_outlined, task.placeLabel),
                    if (showOfficer) _meta(Icons.person_outline, task.assignedToName),
                    if (task.dueDate != null) _meta(Icons.event_outlined, '${formatDateWithDay(task.dueDate)}, ${formatTime(task.dueDate)}'),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TaskStatusPill(task: task, dense: true),
                    if (task.isFromYdp)
                      const StatusPill(label: 'ARAHAN YDP', color: ClayColors.brandRed, background: Color(0xFFFDECEA), icon: Icons.star_rounded, dense: true),
                    if (task.requirePhoto)
                      const StatusPill(label: 'BUKTI GAMBAR', color: StatusColors.grey, background: StatusColors.greyBg, icon: Icons.photo_camera_outlined, dense: true),
                    if (showDeadline)
                      Text(formatDeadline(task.dueDate), style: ClayTypography.bodySmall.copyWith(color: color, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Icon(Icons.chevron_right, color: ClayColors.textDisabled),
            ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: ClayColors.textMuted),
          const SizedBox(width: 4),
          Flexible(child: Text(text, style: ClayTypography.bodySmall, overflow: TextOverflow.ellipsis)),
        ],
      );
}

/// Rounded tinted square with a status icon (leading element of task rows).
class StatusIconTile extends StatelessWidget {
  final Color color;
  final Color background;
  final IconData icon;
  final double size;

  const StatusIconTile({super.key, required this.color, required this.background, required this.icon, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Icon(icon, color: color, size: size * 0.5),
      ),
    );
  }
}

/// White KPI tile: tinted icon, rolling number, label and a status bar that grows in.
class KpiTile extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final Color background;
  final IconData icon;
  final VoidCallback? onTap;

  const KpiTile({
    super.key,
    required this.value,
    required this.label,
    required this.color,
    required this.background,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(ClayRadius.card);
    final tint = background == ClayColors.cardSurface ? color.withValues(alpha: 0.10) : background;
    return Semantics(
      button: onTap != null,
      label: '$label: $value',
      excludeSemantics: true,
      child: Pressable(
        enabled: onTap != null,
        child: Material(
          color: ClayColors.cardSurface,
          shape: RoundedRectangleBorder(borderRadius: radius, side: const BorderSide(color: ClayColors.borderColor)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: color.withValues(alpha: 0.08),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
                            child: Icon(icon, size: 18, color: color),
                          ),
                          const Spacer(),
                          if (onTap != null) Icon(Icons.chevron_right, size: 18, color: color),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: CountUp(value, style: ClayTypography.statValue.copyWith(color: color, height: 1.0, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 4),
                      Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: ClayTypography.statLabel.copyWith(color: ClayColors.textPrimary, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Positioned(left: 0, right: 0, bottom: 0, child: GrowBar(color: color, height: 3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Photo from Google Drive with a graceful placeholder.
class PhotoThumb extends StatelessWidget {
  final String url;
  final double size;
  final VoidCallback? onTap;

  const PhotoThumb({super.key, required this.url, this.size = 84, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => showPhotoViewer(context, url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : Container(width: size, height: size, color: ClayColors.iconBackground, child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
          errorBuilder: (context, error, stack) => Container(
            width: size,
            height: size,
            color: ClayColors.iconBackground,
            child: const Icon(Icons.broken_image_outlined, color: ClayColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

void showPhotoViewer(BuildContext context, String url) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          InteractiveViewer(
            child: Center(
              child: Image.network(url, fit: BoxFit.contain, errorBuilder: (c, e, s) => Padding(
                // Browsers may block Drive images (no CORS headers); offer to open them directly.
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Gambar tidak dapat dipaparkan di sini.', style: TextStyle(color: Colors.white)),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Buka gambar'),
                    ),
                  ],
                ),
              )),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton(
              tooltip: 'Tutup',
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Plain section heading used inside scrolling pages.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Semantics(header: true, child: Text(text, style: ClayTypography.sectionTitle))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// White card with a title used to group form fields or dashboard blocks.
class PanelCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  const PanelCard({super.key, this.title, required this.child, this.action, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    // A Material (not a coloured Container) so ListTiles inside show their ink.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: ClayColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClayRadius.card),
          side: const BorderSide(color: ClayColors.borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Row(
                    children: [
                      Expanded(child: Semantics(header: true, child: Text(title!, style: ClayTypography.sectionTitle))),
                      if (action != null) action!,
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Centered message for empty lists and errors.
class EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final Widget? action;

  const EmptyMessage({super.key, required this.icon, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: ClayColors.cardSurface,
            borderRadius: BorderRadius.circular(ClayRadius.card),
            border: Border.all(color: ClayColors.borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(color: ClayColors.iconBackground, shape: BoxShape.circle),
                child: Icon(icon, size: 32, color: ClayColors.primaryAccent),
              ),
              const SizedBox(height: 14),
              Text(message, textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontSize: 15, color: ClayColors.textPrimary)),
              if (action != null) ...[const SizedBox(height: 14), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for a mandatory reason (reassign / reschedule / cancel). Returns null if cancelled.
Future<String?> askReason(BuildContext context, {required String title, String hint = 'Nyatakan sebab'}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(hintText: hint),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: controller.text.trim().isEmpty ? null : () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Sahkan'),
          ),
        ],
      ),
    ),
  );
}
