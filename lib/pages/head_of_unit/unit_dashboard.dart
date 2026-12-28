// Unit Dashboard - Dashboard for Head of Unit

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../utils/time_helpers.dart';
import '../../providers/providers.dart';
import '../../models/user_model.dart';
import '../../models/models.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/epantau_widgets.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/motion.dart';
import '../profile_page.dart';
import '../notifications_page.dart';
import '../../widgets/officer_status_card.dart';

class UnitDashboard extends ConsumerWidget {
  const UnitDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final unitState = ref.watch(unitProvider);
    final taskState = ref.watch(taskProvider);
    final notificationState = ref.watch(notificationProvider);
    final todayAttendance =
        ref.watch(unitTodayAttendanceProvider).valueOrNull ??
            const <String, AttendanceModel>{};

    final officers = unitState.unitOfficers;
    final presentCount =
        officers.where((o) => todayAttendance[o.id]?.checkIn != null).length;
    final onDutyCount = officers
        .where((o) => todayAttendance[o.id]?.isCurrentlyWorking ?? false)
        .length;

    final today = DateTime.now();
    bool isToday(DateTime? d) =>
        d != null &&
        d.year == today.year &&
        d.month == today.month &&
        d.day == today.day;
    final openTasks =
        taskState.tasks.where((t) => t.isOpen && t.hasStarted).toList();
    final lateCount =
        openTasks.where((t) => t.bucket == MonitorBucket.late).length;
    final pendingCount = openTasks.length - lateCount;
    final doneToday = taskState.tasks
        .where((t) => t.isCompleted && isToday(t.completedAt))
        .length;

    Future<void> refreshAll() async {
      await ref.read(attendanceProvider.notifier).refresh();
      await ref.read(taskProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
      ref.invalidate(unitTodayAttendanceProvider);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(unitTodayAttendanceProvider);
          await ref.read(taskProvider.notifier).refresh();
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: ClaySpacing.lg),
          children: [
            HeroHeader(
              eyebrow: 'Pasukan Saya',
              title: unitState.selectedUnit?.name ?? 'Jabatan',
              subtitle:
                  '${user?.name ?? 'Ketua Jabatan'} · ${formatDateWithDay(today)}',
              avatarText: initialsOf(user?.name),
              onAvatarTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (context) => const ProfilePage())),
              actions: [
                ClayHeaderAction(
                    icon: Icons.refresh,
                    semanticLabel: 'Muat semula',
                    onPressed: refreshAll),
                ClayHeaderAction(
                  icon: Icons.notifications_outlined,
                  semanticLabel: 'Notifikasi',
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const NotificationsPage())),
                  badge: notificationState.unreadCount > 0
                      ? CountBadge(notificationState.unreadCount)
                      : null,
                ),
              ],
              overlap: _attendanceSummary(
                  present: presentCount,
                  onDuty: onDutyCount,
                  total: officers.length),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(ClaySpacing.pagePadding,
                  ClaySpacing.md, ClaySpacing.pagePadding, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: staggered(startIndex: 3, [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                            child: KpiTile(
                                value: '$pendingCount',
                                label: 'Belum selesai',
                                color: StatusColors.yellow,
                                background: StatusColors.yellowBg,
                                icon: Icons.schedule)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: KpiTile(
                                value: '$lateCount',
                                label: 'Lewat',
                                color: StatusColors.red,
                                background: StatusColors.redBg,
                                icon: Icons.error)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: KpiTile(
                                value: '$doneToday',
                                label: 'Selesai hari ini',
                                color: StatusColors.green,
                                background: StatusColors.greenBg,
                                icon: Icons.check_circle)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: ClaySpacing.md),
                    child: SectionLabel(
                      'Status Pasukan',
                      trailing: officers.isEmpty
                          ? null
                          : Text('$onDutyCount/${officers.length} bertugas',
                              style: ClayTypography.metadata),
                    ),
                  ),
                  if (unitState.units.isEmpty)
                    const EmptyMessage(
                        icon: Icons.apartment,
                        message: 'Tiada jabatan ditetapkan untuk akaun anda.')
                  else if (officers.isEmpty)
                    const EmptyMessage(
                        icon: Icons.group_outlined,
                        message: 'Tiada pegawai dalam jabatan ini.')
                  else
                    ...officers.map((officer) {
                      final record = todayAttendance[officer.id];
                      final isOnline = record?.isCurrentlyWorking ?? false;
                      return OfficerStatusCard(
                        officer: officer,
                        isOnline: isOnline,
                        currentLocation:
                            isOnline ? record?.checkIn?.address : null,
                        onRequestLocation: () =>
                            _showRequestLocationDialog(context, ref, officer),
                        onAssignTask: () =>
                            _showAssignTaskDialog(context, ref, officer),
                      );
                    }),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "x of y officers checked in today" with a progress bar.
  Widget _attendanceSummary(
      {required int present, required int onDuty, required int total}) {
    final ratio = total == 0 ? 0.0 : present / total;
    return ClayCard(
      raised: true,
      margin: EdgeInsets.zero,
      borderRadius: 20,
      semanticLabel: '$present daripada $total pegawai hadir hari ini',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kehadiran pasukan hari ini', style: ClayTypography.metadata),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CountUp('$present', style: ClayTypography.statValue),
              Padding(
                padding: const EdgeInsets.only(bottom: 3, left: 4),
                child:
                    Text('/ $total pegawai hadir', style: ClayTypography.body),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 8,
            decoration: BoxDecoration(
                color: ClayColors.iconBackground,
                borderRadius: BorderRadius.circular(4)),
            alignment: Alignment.centerLeft,
            child: GrowBar(
                color: StatusColors.green,
                height: 8,
                fraction: ratio,
                radius: BorderRadius.circular(4)),
          ),
          const SizedBox(height: 8),
          Text(
              '$onDuty sedang bertugas · ${total - present} belum daftar masuk',
              style: ClayTypography.bodySmall),
        ],
      ),
    );
  }

  void _showRequestLocationDialog(
      BuildContext context, WidgetRef ref, UserModel officer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Minta Lokasi'),
        content: Text(
            'Minta ${officer.name} berkongsi lokasi semasa? Satu tugasan akan dicipta dan pegawai akan dimaklumkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ref.read(taskProvider.notifier).createTaskWithParams(
                      title: 'Permintaan Kongsi Lokasi',
                      description:
                          'Anda diminta berkongsi lokasi semasa. Sila hantar lokasi melalui halaman Kongsi Lokasi.',
                      assignedTo: officer.id,
                      assignedToName: officer.name,
                      unitId: officer.unitId ?? '',
                      priority: TaskPriority.high,
                      taskType: TaskType.locationCheckIn,
                    );
                await ref.read(notificationProvider.notifier).sendNotification(
                      userId: officer.id,
                      title: 'Permintaan Lokasi',
                      body:
                          'Ketua anda meminta lokasi semasa anda. Sila kongsi sekarang.',
                      type: NotificationType.locationReminder,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Permintaan lokasi dihantar kepada ${officer.name}')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ralat: ${e.toString()}'),
                      backgroundColor: ClayColors.clayRed,
                    ),
                  );
                }
              }
            },
            child: const Text('Hantar'),
          ),
        ],
      ),
    );
  }

  void _showAssignTaskDialog(
      BuildContext context, WidgetRef ref, UserModel officer) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final locationDescriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    TaskType selectedTaskType = TaskType.locationCheckIn;
    TaskPriority selectedPriority = TaskPriority.medium;
    DateTime? dueDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Beri Tugasan kepada ${officer.name}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: titleController,
                    style: const TextStyle(
                        fontSize: 16, color: ClayColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Tajuk',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Sila masukkan tajuk';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    style: const TextStyle(
                        fontSize: 16, color: ClayColors.textPrimary),
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan',
                      prefixIcon: Icon(Icons.description),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Sila masukkan keterangan';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text('Jenis tugasan', style: ClayTypography.metadata),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<TaskType>(
                    initialValue: selectedTaskType,
                    style: const TextStyle(
                        fontSize: 16, color: ClayColors.textPrimary),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: const [TaskType.locationCheckIn, TaskType.general]
                        .map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type == TaskType.locationCheckIn
                            ? 'Kongsi lokasi'
                            : 'Umum'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedTaskType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  if (selectedTaskType == TaskType.locationCheckIn)
                    TextFormField(
                      controller: locationDescriptionController,
                      style: const TextStyle(
                          fontSize: 16, color: ClayColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Keterangan lokasi',
                        prefixIcon: Icon(Icons.location_on),
                        hintText: 'Contoh: Pejabat Utama, Aras 2',
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text('Keutamaan', style: ClayTypography.metadata),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: selectedPriority,
                    style: const TextStyle(
                        fontSize: 16, color: ClayColors.textPrimary),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.flag),
                    ),
                    items: TaskPriority.values.map((priority) {
                      return DropdownMenuItem(
                        value: priority,
                        child: Text(priorityLabel(priority)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedPriority = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.calendar_today,
                        color: ClayColors.textSecondary),
                    title: Text(
                      dueDate != null
                          ? 'Tarikh akhir: ${formatDate(dueDate)}'
                          : 'Tetapkan tarikh akhir (pilihan)',
                      style: const TextStyle(
                          fontSize: 16, color: ClayColors.textPrimary),
                    ),
                    trailing: const Icon(Icons.chevron_right,
                        color: ClayColors.textSecondary),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => dueDate = picked);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    await ref.read(taskProvider.notifier).createTaskWithParams(
                          title: titleController.text.trim(),
                          description: descriptionController.text.trim(),
                          assignedTo: officer.id,
                          assignedToName: officer.name,
                          unitId: officer.unitId ?? '',
                          priority: selectedPriority,
                          taskType: selectedTaskType,
                          locationDescription:
                              selectedTaskType == TaskType.locationCheckIn
                                  ? locationDescriptionController.text.trim()
                                  : null,
                          dueDate: dueDate,
                        );
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content:
                                Text('Tugasan diberi kepada ${officer.name}')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Ralat: ${e.toString()}'),
                          backgroundColor: ClayColors.clayRed,
                        ),
                      );
                    }
                  }
                }
              },
              child: const Text('Beri Tugasan'),
            ),
          ],
        ),
      ),
    );
  }
}
