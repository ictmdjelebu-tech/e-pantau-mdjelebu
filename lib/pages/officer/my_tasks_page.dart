// My Tasks Page - the officer's mobile view: Hari ini / Akan datang / Selesai.
// Kept deliberately simple: see the task, start monitoring, send the report.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/error_helper.dart';
import '../../widgets/epantau_widgets.dart';
import '../monitoring/task_detail_page.dart';

class MyTasksPage extends ConsumerWidget {
  const MyTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskState = ref.watch(taskProvider);
    final tasks = taskState.assignedTasks;

    int byDue(TaskModel a, TaskModel b) =>
        (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100));

    final open = tasks.where((t) => t.isOpen && t.hasStarted).toList()
      ..sort((a, b) {
        // LEWAT first, then nearest deadline
        final late = (b.bucket == MonitorBucket.late ? 1 : 0) - (a.bucket == MonitorBucket.late ? 1 : 0);
        return late != 0 ? late : byDue(a, b);
      });
    final upcoming = tasks.where((t) => t.isOpen && !t.hasStarted).toList()..sort(byDue);
    final done = tasks.where((t) => !t.isOpen).toList()
      ..sort((a, b) => (b.completedAt ?? b.updatedAt).compareTo(a.completedAt ?? a.updatedAt));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Tugasan Saya'),
          actions: [
            IconButton(tooltip: 'Muat semula', icon: const Icon(Icons.refresh), onPressed: () => ref.read(taskProvider.notifier).refresh()),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Hari Ini (${open.length})'),
              Tab(text: 'Akan Datang (${upcoming.length})'),
              Tab(text: 'Selesai (${done.length})'),
            ],
          ),
        ),
        body: taskState.isLoading && tasks.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : taskState.error != null && tasks.isEmpty
                ? EmptyMessage(
                    icon: Icons.cloud_off,
                    message: ErrorHelper.formatErrorMessage(taskState.error!),
                    action: ElevatedButton(onPressed: () => ref.read(taskProvider.notifier).refresh(), child: const Text('Cuba lagi')),
                  )
                : TabBarView(
                    children: [
                      _TaskList(tasks: open, empty: 'Tiada tugasan untuk hari ini. Syabas!'),
                      _TaskList(tasks: upcoming, empty: 'Tiada tugasan akan datang dalam 7 hari.'),
                      _TaskList(tasks: done, empty: 'Belum ada tugasan selesai.'),
                    ],
                  ),
      ),
    );
  }
}

class _TaskList extends ConsumerWidget {
  final List<TaskModel> tasks;
  final String empty;

  const _TaskList({required this.tasks, required this.empty});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.read(taskProvider.notifier).refresh(),
      child: tasks.isEmpty
          ? ListView(children: [const SizedBox(height: 60), EmptyMessage(icon: Icons.task_alt, message: empty)])
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: tasks.length,
              itemBuilder: (context, i) => TaskTile(
                task: tasks[i],
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailPage(taskId: tasks[i].id)));
                  ref.read(taskProvider.notifier).refresh();
                },
              ),
            ),
    );
  }
}
