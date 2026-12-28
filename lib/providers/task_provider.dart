// Task Provider - Riverpod state management for monitoring tasks

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/task_service.dart';
import 'auth_provider.dart';

// Task state
class TaskState {
  final List<TaskModel> tasks;
  final List<TaskModel> assignedTasks;
  final List<TaskModel> createdTasks;
  final bool isLoading;
  final String? error;

  const TaskState({
    this.tasks = const [],
    this.assignedTasks = const [],
    this.createdTasks = const [],
    this.isLoading = false,
    this.error,
  });

  TaskState copyWith({
    List<TaskModel>? tasks,
    List<TaskModel>? assignedTasks,
    List<TaskModel>? createdTasks,
    bool? isLoading,
    String? error,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      assignedTasks: assignedTasks ?? this.assignedTasks,
      createdTasks: createdTasks ?? this.createdTasks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<TaskModel> get pendingTasks => tasks.where((t) => t.bucket == MonitorBucket.pending).toList();
  List<TaskModel> get inProgressTasks => tasks.where((t) => t.status == TaskStatus.inProgress).toList();
  List<TaskModel> get completedTasks => tasks.where((t) => t.isCompleted).toList();
  List<TaskModel> get overdueTasks => tasks.where((t) => t.bucket == MonitorBucket.late).toList();
}

// How far back task lists reach (older history is on the dashboard / Sheet)
const _historyDays = 45;

// Task notifier
class TaskNotifier extends StateNotifier<TaskState> {
  final TaskService _taskService;
  final UserModel? _currentUser;

  TaskNotifier(this._taskService, this._currentUser) : super(const TaskState()) {
    if (_currentUser != null) {
      _init();
    }
  }

  Future<void> _init() async {
    if (!mounted) return;
    state = state.copyWith(isLoading: true);
    try {
      await _loadTasks();
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> _loadTasks() async {
    final user = _currentUser;
    if (user == null) return;
    final from = DateTime.now().subtract(const Duration(days: _historyDays));

    // The server scopes results by role: officers get their own tasks,
    // heads of department get their department, admin / YDP get everything.
    final tasks = await _taskService.listTasks(from: from);
    if (!mounted) return;
    state = state.copyWith(
      tasks: tasks,
      assignedTasks: tasks.where((t) => t.assignedTo == user.id).toList(),
      createdTasks: tasks.where((t) => t.assignedBy == user.id).toList(),
    );
  }

  void _replace(TaskModel updated) {
    List<TaskModel> swap(List<TaskModel> list) => list.map((t) => t.id == updated.id ? updated : t).toList();
    state = state.copyWith(
      tasks: swap(state.tasks),
      assignedTasks: swap(state.assignedTasks),
      createdTasks: swap(state.createdTasks),
    );
  }

  Future<TaskModel?> createTask(TaskModel task) async {
    final user = _currentUser;
    if (user == null) {
      state = state.copyWith(error: 'Pengguna belum log masuk.');
      return null;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      // The server notifies the assigned officer.
      final created = await _taskService.createTask(user, task);
      await _loadTasks();
      state = state.copyWith(isLoading: false);
      return created;
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
      return null;
    }
  }

  // Convenience method for creating tasks with individual parameters
  Future<TaskModel?> createTaskWithParams({
    required String title,
    required String description,
    required String assignedTo,
    required String assignedToName,
    required String unitId,
    TaskPriority priority = TaskPriority.medium,
    TaskType taskType = TaskType.general,
    String? locationDescription,
    String? siteId,
    String? category,
    DateTime? dueDate,
    bool requirePhoto = false,
    int minPhotos = 0,
  }) async {
    final currentUser = _currentUser;
    if (currentUser == null) {
      state = state.copyWith(error: 'Pengguna belum log masuk.');
      return null;
    }

    final task = TaskModel(
      id: '',
      title: title,
      description: description,
      assignedBy: currentUser.id,
      assignedByName: currentUser.name,
      assignedTo: assignedTo,
      assignedToName: assignedToName,
      unitId: unitId,
      priority: priority,
      taskType: taskType,
      locationDescription: locationDescription,
      siteId: siteId,
      category: category,
      dueDate: dueDate,
      requirePhoto: requirePhoto,
      minPhotos: requirePhoto ? (minPhotos < 1 ? 1 : minPhotos) : 0,
      requireGps: requirePhoto,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return createTask(task);
  }

  Future<void> updateTaskStatus(
    String taskId,
    TaskStatus status, {
    String? notes,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      // The server notifies whoever assigned the task when it is completed.
      final updated = await _taskService.updateTaskStatus(
        user: user,
        taskId: taskId,
        status: status,
        notes: notes,
      );
      _replace(updated);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  /// Called after a report is submitted or a manager changes a task elsewhere.
  void applyUpdate(TaskModel updated) => _replace(updated);

  Future<void> addProgressUpdate(
    String taskId, {
    required TaskStatus status,
    required String notes,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      await _taskService.addProgressUpdate(
        user: user,
        taskId: taskId,
        status: status,
        notes: notes,
      );
      await _loadTasks();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> deleteTask(String taskId) async {
    final user = _currentUser;
    if (user == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      await _taskService.deleteTask(user, taskId);
      await _loadTasks();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    try {
      await _loadTasks();
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

// Providers
final taskServiceProvider = Provider<TaskService>((ref) {
  return TaskService();
});

final taskProvider = StateNotifierProvider<TaskNotifier, TaskState>((ref) {
  final service = ref.watch(taskServiceProvider);
  final currentUser = ref.watch(currentUserProvider);
  return TaskNotifier(service, currentUser);
});

// Convenience providers
final allTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).tasks;
});

final pendingTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).pendingTasks;
});

final inProgressTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).inProgressTasks;
});

final completedTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).completedTasks;
});

final overdueTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).overdueTasks;
});

final assignedTasksProvider = Provider<List<TaskModel>>((ref) {
  return ref.watch(taskProvider).assignedTasks;
});

// Full detail (report, issues, change history) for one task
final taskDetailProvider = FutureProvider.autoDispose.family<TaskDetail, String>((ref, taskId) {
  return ref.watch(taskServiceProvider).getDetail(taskId);
});
