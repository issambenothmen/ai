import 'package:flutter/foundation.dart';
import '../models/task.dart';
import '../services/api_service.dart';

class TaskProvider extends ChangeNotifier {
  final ApiService _api;
  TaskProvider(this._api);

  List<Task> tasks = [];
  bool loading = false;
  String? error;

  // ✅ يمنع double requests على نفس task (status/override)
  final Set<int> _updating = {};

  bool isUpdating(int id) => _updating.contains(id);

  // =====================
  // GETTERS (tabs)
  // =====================
  List<Task> get completedTasks => tasks.where((t) => t.status == 'done').toList();

  List<Task> get incompleteTasks => tasks.where((t) => t.status != 'done').toList();

  int get completedCount => completedTasks.length;
  int get incompleteCount => incompleteTasks.length;

  // =====================
  // FETCH
  // =====================
  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      tasks = await _api.fetchTasks();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // =====================
  // CREATE
  // =====================
  Future<void> addTask({
  required String title,
  String? description,
  String priority = 'medium',
  String status = 'todo',
  int? specialiteId,
  DateTime? dateDebut,
  DateTime? dateFin,
  List<int>? sharedWithUserIds,
}) async {
  loading = true;
  error = null;
  notifyListeners();

  try {
    final created = await _api.createTask(
      title: title,
      description: description,
      priority: priority,
      status: status,
      specialiteId: specialiteId,
      dateDebut: dateDebut,
      dateFin: dateFin,
      sharedWithUserIds: sharedWithUserIds,
    );
    tasks = [created, ...tasks];
  } catch (e) {
    error = e.toString();
  } finally {
    loading = false;
    notifyListeners();
  }
}


  // =====================
  // TOGGLE DONE (status)
  // =====================
  Future<void> toggleComplete(int id, bool makeDone) async {
    if (_updating.contains(id)) return; // ✅ prevent spam
    _updating.add(id);
    error = null;

    final i = tasks.indexWhere((t) => t.id == id);
    if (i == -1) {
      _updating.remove(id);
      return;
    }

    final old = tasks[i];
    final newStatus = makeDone ? 'done' : 'todo';

    // optimistic UI
    tasks[i] = old.copyWith(status: newStatus);
    notifyListeners();

    try {
      final updated = await _api.updateTaskStatus(id, newStatus);
      tasks[i] = updated;
    } catch (e) {
      // rollback
      tasks[i] = old;
      error = e.toString();
    } finally {
      _updating.remove(id);
      notifyListeners();
    }
  }

  // =====================
  // OVERRIDE (is_overridden + override_reason)
  // =====================
  Future<void> overrideTask(int id, String reason) async {
    if (_updating.contains(id)) return; // ✅ prevent spam
    _updating.add(id);
    error = null;

    final i = tasks.indexWhere((t) => t.id == id);
    if (i == -1) {
      _updating.remove(id);
      return;
    }

    final old = tasks[i];

    // optimistic UI (يعطي احساس سريع للمستخدم)
    // ⚠️ يلزم Task.copyWith يدعم isOverridden/overrideReason
    tasks[i] = old.copyWith(
      isOverridden: true,
      overrideReason: reason,
    );
    notifyListeners();

    try {
      final updated = await _api.overrideTask(id: id, reason: reason);
      tasks[i] = updated;
    } catch (e) {
      tasks[i] = old;
      error = e.toString();
    } finally {
      _updating.remove(id);
      notifyListeners();
    }
  }

  // =====================
  // CLEAR OVERRIDE (اختياري)
  // =====================
  Future<void> clearOverride(int id) async {
    if (_updating.contains(id)) return;
    _updating.add(id);
    error = null;

    final i = tasks.indexWhere((t) => t.id == id);
    if (i == -1) {
      _updating.remove(id);
      return;
    }

    final old = tasks[i];

    // optimistic UI
    tasks[i] = old.copyWith(
      isOverridden: false,
      overrideReason: '',
    );
    notifyListeners();

    try {
      final updated = await _api.clearOverride(id);
      tasks[i] = updated;
    } catch (e) {
      tasks[i] = old;
      error = e.toString();
    } finally {
      _updating.remove(id);
      notifyListeners();
    }
  }

  // =====================
  // DELETE
  // =====================
  Future<void> delete(Task task) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      await _api.deleteTask(task.id);
      tasks.removeWhere((t) => t.id == task.id);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
