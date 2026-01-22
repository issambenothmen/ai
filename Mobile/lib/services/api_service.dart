import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../core/token_store.dart';
import '../models/task.dart';
import '../models/ai_action_request.dart';
import '../models/user_mini.dart';

class ApiService {
  final TokenStore _store;
  String? _tokenCache;

  ApiService({TokenStore? store}) : _store = store ?? TokenStore();

  // =========================
  // TOKEN
  // =========================
  Future<String?> _token() async {
    _tokenCache ??= await _store.read();
    return _tokenCache;
  }

  Future<String?> loadSavedToken() async {
    _tokenCache = await _store.read();
    return _tokenCache;
  }

  Future<void> setToken(String? token) async {
    _tokenCache = token;
    if (token == null || token.isEmpty) {
      await _store.clear();
    } else {
      await _store.save(token);
    }
  }

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (auth) {
      final t = await _token();
      if (t != null && t.isNotEmpty) {
        h['Authorization'] = 'Token $t';
      }
    }
    return h;
  }

  dynamic _decode(http.Response res) {
    if (res.body.isEmpty) return null;
    try {
      return jsonDecode(res.body);
    } catch (_) {
      return res.body;
    }
  }

  // =========================
  // AUTH
  // =========================
  Future<String> login({
    required String username,
    required String password,
  }) async {
    final res = await http.post(
      ApiConfig.uri('/auth/login/'),
      headers: await _headers(auth: false),
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 200) {
      throw Exception('Login failed: ${res.statusCode} ${res.body}');
    }

    final data = (_decode(res) as Map?)?.cast<String, dynamic>() ?? {};
    final token =
        (data['token'] ?? data['key'] ?? data['access'] ?? '').toString();

    if (token.isEmpty) throw Exception('Login: token missing');

    await setToken(token);
    return token;
  }

  Future<String> register({
    required String username,
    required String password,
  }) async {
    final res = await http.post(
      ApiConfig.uri('/auth/register/'),
      headers: await _headers(auth: false),
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception('Register failed: ${res.statusCode} ${res.body}');
    }

    final data = (_decode(res) as Map?)?.cast<String, dynamic>() ?? {};
    final token =
        (data['token'] ?? data['key'] ?? data['access'] ?? '').toString();

    if (token.isNotEmpty) await setToken(token);
    return token;
  }

  Future<void> logout() async {
    try {
      await http.post(
        ApiConfig.uri('/auth/logout/'),
        headers: await _headers(),
      );
    } catch (_) {}
    await setToken(null);
  }

  // =========================
  // TASKS
  // =========================
  Future<List<Task>> fetchTasks() async {
    final res = await http.get(
      ApiConfig.uri('/tasks/'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) {
      throw Exception('Fetch tasks failed: ${res.statusCode} ${res.body}');
    }

    final data = _decode(res);

    if (data is List) {
      return data.map((e) => Task.fromJson(e)).toList();
    }
    if (data is Map && data['results'] is List) {
      return (data['results'] as List).map((e) => Task.fromJson(e)).toList();
    }
    return [];
  }

  /// ✅ create task: Django يحب status (todo/doing/done)
Future<Task> createTask({
  required String title,
  String? description,
  String priority = 'medium',
  String status = 'todo',                // todo/doing/done
  int? specialiteId,                     // FK id
  DateTime? dateDebut,
  DateTime? dateFin,
  List<int>? sharedWithUserIds,          // users ids
}) async {
  final body = <String, dynamic>{
    'title': title,
    'description': description ?? '',
    'priority': priority,
    'status': status,
    'specialite': specialiteId,          // مهم: key = specialite
    'date_debut': dateDebut?.toIso8601String(),
    'date_fin': dateFin?.toIso8601String(),
    'shared_with': sharedWithUserIds ?? [],
  };

  // نحّي null keys باش DRF ما يتقلقش
  body.removeWhere((k, v) => v == null);

  final res = await http.post(
    ApiConfig.uri('/tasks/'),
    headers: await _headers(),
    body: jsonEncode(body),
  );

  if (res.statusCode != 201 && res.statusCode != 200) {
    throw Exception('Create task failed: ${res.statusCode} ${res.body}');
  }

  return Task.fromJson(_decode(res));
}


  /// ✅ update كامل task (PATCH)
  Future<Task> updateTask(Task task) async {
    final res = await http.patch(
      ApiConfig.uri('/tasks/${task.id}/'),
      headers: await _headers(),
      body: jsonEncode(task.toJson()),
    );

    if (res.statusCode != 200) {
      throw Exception('Update task failed: ${res.statusCode} ${res.body}');
    }

    return Task.fromJson(_decode(res));
  }

  /// ✅ Toggle done: نبدّل status فقط
  Future<Task> updateTaskStatus(int id, String status) async {
    final res = await http.patch(
      ApiConfig.uri('/tasks/$id/'),
      headers: await _headers(),
      body: jsonEncode({'status': status}),
    );

    if (res.statusCode != 200) {
      throw Exception('Update status failed: ${res.statusCode} ${res.body}');
    }

    return Task.fromJson(_decode(res));
  }

  /// ✅ OVERRIDE: يسجّل overridden_at و overridden_by من السيرفر
Future<Task> overrideTask({required int id, required String reason}) async {
  final res = await http.patch(
    ApiConfig.uri('/tasks/$id/'),
    headers: await _headers(),
    body: jsonEncode({
      'is_overridden': true,
      'override_reason': reason,
    }),
  );

  if (res.statusCode != 200) {
    throw Exception('Override failed: ${res.statusCode} ${res.body}');
  }

  return Task.fromJson(_decode(res));
}

  /// (اختياري) Cancel override
Future<Task> clearOverride(int id) async {
  final res = await http.patch(
    ApiConfig.uri('/tasks/$id/'),
    headers: await _headers(),
    body: jsonEncode({
      'is_overridden': false,
      'override_reason': '',
    }),
  );

  if (res.statusCode != 200) {
    throw Exception('Clear override failed: ${res.statusCode} ${res.body}');
  }

  return Task.fromJson(_decode(res));
}

  Future<void> deleteTask(int id) async {
    final res = await http.delete(
      ApiConfig.uri('/tasks/$id/'),
      headers: await _headers(),
    );

    if (res.statusCode != 204 && res.statusCode != 200) {
      throw Exception('Delete task failed: ${res.statusCode} ${res.body}');
    }
  }

  // =========================
  // AI ACTIONS (✅ trailing slash)
  // =========================
  Future<List<AiActionRequest>> fetchAiActions() async {
    final res = await http.get(
      ApiConfig.uri('/ai-actions/'),
      headers: await _headers(),
    );

    if (res.statusCode != 200) {
      throw Exception('Fetch ai-actions failed: ${res.statusCode} ${res.body}');
    }

    final data = _decode(res);

    if (data is List) {
      return data.map((e) => AiActionRequest.fromJson(e)).toList();
    }
    if (data is Map && data['results'] is List) {
      return (data['results'] as List)
          .map((e) => AiActionRequest.fromJson(e))
          .toList();
    }
    return [];
  }

  // aliases
  Future<void> executeAiAction(int id) async => approveAiAction(id);
  Future<void> rollbackAiAction(int id) async => rejectAiAction(id);

  Future<void> approveAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/approve/'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Approve failed: ${res.statusCode} ${res.body}');
    }
  }

  Future<void> rejectAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/reject/'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Reject failed: ${res.statusCode} ${res.body}');
    }
  }

  Future<void> executeAiActionNow(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/execute/'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Execute failed: ${res.statusCode} ${res.body}');
    }
  }

  Future<void> rollbackAiActionNow(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/rollback/'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Rollback failed: ${res.statusCode} ${res.body}');
    }
  }

  // =========================
  // CHATBOT (NOT IMPLEMENTED)
  // =========================
  Future<String> chat(String message) async {
    throw UnimplementedError('Chat endpoint not implemented on backend yet');
  }
}
