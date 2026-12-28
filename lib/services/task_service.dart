// Task Service - monitoring tasks via the e-PANTAU API.
// Permissions are enforced by the server; the UI only hides actions a role cannot use.

import '../models/models.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

class TaskService {
  final ApiClient _api;

  TaskService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<List<TaskModel>> listTasks({
    String? assignedTo,
    String? assignedBy,
    String? unitId,
    String? siteId,
    TaskSource? source,
    List<TaskStatus>? statuses,
    DateTime? from,
    DateTime? to,
    bool openOnly = false,
    int limit = 500,
  }) async {
    return mapList(
      await _api.call('tasks.list', {
        if (assignedTo != null) 'assignedTo': assignedTo,
        if (assignedBy != null) 'assignedBy': assignedBy,
        if (unitId != null) 'unitId': unitId,
        if (siteId != null) 'siteId': siteId,
        if (source != null) 'source': source.name,
        if (statuses != null) 'status': statuses.map((s) => s.name).toList(),
        if (from != null) 'from': ymd(from),
        if (to != null) 'to': ymd(to),
        if (openOnly) 'openOnly': true,
        'limit': limit,
      }),
      TaskModel.fromJson,
    );
  }

  // All tasks visible to the user (admin / YDP: everything)
  Future<List<TaskModel>> getAllTasks(UserModel user, {int limit = 500}) => listTasks(limit: limit);

  Future<List<TaskModel>> getUnitTasks(UserModel user, String unitId, {int limit = 500}) =>
      listTasks(unitId: unitId, limit: limit);

  Future<List<TaskModel>> getAssignedTasks(UserModel user, String userId, {int limit = 500}) =>
      listTasks(assignedTo: userId, limit: limit);

  Future<List<TaskModel>> getCreatedTasks(UserModel user, String userId, {int limit = 500}) =>
      listTasks(assignedBy: userId, limit: limit);

  Future<TaskDetail> getDetail(String taskId) async {
    return TaskDetail.fromJson(Map<String, dynamic>.from(await _api.call('tasks.get', {'id': taskId})));
  }

  Future<TaskModel?> getTask(UserModel user, String taskId) async => (await getDetail(taskId)).task;

  // Directive / Arahan (Admin, YDP, Ketua Jabatan)
  Future<TaskModel> createTask(UserModel user, TaskModel task) async {
    final data = await _api.call('tasks.create', {
      'title': task.title,
      'description': task.description,
      'assignedTo': task.assignedTo,
      'dueDate': dateToJson(task.dueDate ?? DateTime.now().add(const Duration(days: 3))),
      'priority': task.priority.name,
      'taskType': task.taskType.name,
      'category': task.category,
      'siteId': task.siteId,
      'locationDescription': task.locationDescription,
      'requirePhoto': task.requirePhoto,
      'minPhotos': task.minPhotos,
      'requireGps': task.requireGps,
    });
    return TaskModel.fromJson(Map<String, dynamic>.from(data));
  }

  // Assignee marks a simple task in progress / completed (photo tasks need a report instead)
  Future<TaskModel> updateTaskStatus({
    required UserModel user,
    required String taskId,
    required TaskStatus status,
    String? notes,
  }) async {
    final data = await _api.call('tasks.updateStatus', {'id': taskId, 'status': status.name, 'notes': notes});
    return TaskModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> addProgressUpdate({
    required UserModel user,
    required String taskId,
    required TaskStatus status,
    required String notes,
  }) async {
    await _api.call('tasks.addProgress', {'id': taskId, 'status': status.name, 'notes': notes});
  }

  // Officer on leave / official duty: hand the task to someone else (reason is recorded)
  Future<TaskModel> reassign(String taskId, {required String assignedTo, required String reason}) async {
    return TaskModel.fromJson(Map<String, dynamic>.from(
        await _api.call('tasks.reassign', {'id': taskId, 'assignedTo': assignedTo, 'reason': reason})));
  }

  Future<TaskModel> reschedule(String taskId, {required DateTime dueDate, required String reason}) async {
    return TaskModel.fromJson(Map<String, dynamic>.from(
        await _api.call('tasks.reschedule', {'id': taskId, 'dueDate': dateToJson(dueDate), 'reason': reason})));
  }

  Future<TaskModel> cancel(String taskId, {required String reason}) async {
    return TaskModel.fromJson(
        Map<String, dynamic>.from(await _api.call('tasks.cancel', {'id': taskId, 'reason': reason})));
  }

  Future<void> deleteTask(UserModel user, String taskId) async {
    await _api.call('tasks.delete', {'id': taskId});
  }
}
