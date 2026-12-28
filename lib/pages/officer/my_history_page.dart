// My History Page - Personal attendance and location history

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';

class MyHistoryPage extends ConsumerWidget {
  const MyHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceState = ref.watch(attendanceProvider);
    final locationState = ref.watch(locationProvider);
    final taskState = ref.watch(taskProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Sejarah Saya'),
          actions: [
            ClayHeaderAction(
              icon: Icons.refresh,
              semanticLabel: 'Muat semula',
              onPressed: () {
                ref.read(attendanceProvider.notifier).refresh();
                ref.read(locationProvider.notifier).refresh();
                ref.read(taskProvider.notifier).refresh();
              },
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            labelStyle: ClayTypography.bodySmall.copyWith(fontWeight: FontWeight.w600),
            unselectedLabelStyle: ClayTypography.bodySmall,
            labelColor: ClayColors.primaryAccent,
            unselectedLabelColor: ClayColors.textMuted,
            indicatorColor: ClayColors.primaryAccent,
            tabs: const [
              Tab(icon: Icon(Icons.fingerprint), text: 'Kehadiran'),
              Tab(icon: Icon(Icons.location_on), text: 'Lokasi'),
              Tab(icon: Icon(Icons.assignment_turned_in), text: 'Tugasan'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAttendanceList(context, attendanceState),
            _buildLocationList(context, locationState),
            _buildTasksList(context, taskState),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceList(BuildContext context, dynamic state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final history = state.history;
    if (history.isEmpty) {
      return Center(
        child: Text('Belum ada rekod kehadiran', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final record = history[index];
        return ClayCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: record.isCheckedIn
                      ? ClayColors.secondaryAccent.withValues(alpha: 0.12)
                      : ClayColors.textMuted.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  record.isCheckedIn ? Icons.check : Icons.access_time,
                  color: record.isCheckedIn ? ClayColors.secondaryAccent : ClayColors.textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.date, style: ClayTypography.cardTitle),
                    const SizedBox(height: 4),
                    if (record.checkIn != null)
                      Text('Masuk: ${formatTime(record.checkIn!.time)}', style: ClayTypography.bodySmall),
                    if (record.checkOut != null)
                      Text('Keluar: ${formatTime(record.checkOut!.time)}', style: ClayTypography.bodySmall),
                    if (record.totalHours != null)
                      Text('Jam: ${record.totalHours!.toStringAsFixed(2)}', style: ClayTypography.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTasksList(BuildContext context, dynamic state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final completedTasks = (state.assignedTasks as List)
        .where((t) => t.status == TaskStatus.completed)
        .toList();

    if (completedTasks.isEmpty) {
      return Center(
        child: Text('Belum ada tugasan selesai', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: completedTasks.length,
      itemBuilder: (context, index) {
        final task = completedTasks[index];
        return ClayCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ClayColors.secondaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.check_circle, color: ClayColors.secondaryAccent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.title, style: ClayTypography.cardTitle),
                    const SizedBox(height: 4),
                    Text(task.statusDisplayName, style: ClayTypography.bodySmall),
                    if (task.completedAt != null)
                      Text('Selesai: ${formatDateTime(task.completedAt!)}', style: ClayTypography.bodySmall),
                    if (task.assignedByName != null && (task.assignedByName as String).isNotEmpty)
                      Text('Diberi oleh: ${task.assignedByName}', style: ClayTypography.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocationList(BuildContext context, dynamic state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final logs = state.logs;
    if (logs.isEmpty) {
      return Center(
        child: Text('Belum ada rekod lokasi', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        return ClayCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ClayColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.location_on, color: ClayColors.primaryAccent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(log.activityTitle, style: ClayTypography.cardTitle),
                    const SizedBox(height: 4),
                    Text('${log.displayStatus}', style: ClayTypography.bodySmall),
                    Text(formatDateTime(log.timestamp), style: ClayTypography.bodySmall),
                    if (log.address.isNotEmpty)
                      Text(
                        log.address,
                        style: ClayTypography.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (log.isEdited)
                const Icon(Icons.edit, size: 16, color: ClayColors.textMuted),
            ],
          ),
        );
      },
    );
  }
}
