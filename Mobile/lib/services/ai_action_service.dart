import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../core/token_store.dart';
import '../models/task.dart';
import '../models/ai_action_request.dart';

class ApiService {
  final TokenStore _store = TokenStore();
  String? _token;

  ApiService({String? token}) {
    _token = token;
  }

  Future<void> setToken(String? token) async {
    _token = token;
    if (token == null || token.isEmpty) {
      await _store.clear();
    } else {
      await _store.saveToken(token);
    }
  }

  Future<String?> getToken() async {
    if (_token != null && _token!.isNotEmpty) return _token;
    final saved = await _store.readToken();
    _token = saved;
    return _token;
  }

  Future<Map<String, String>> _headers({bool jsonBody = false}) async {
    final h = <String, String>{};
    if (jsonBody) h['Content-Type'] = 'application/json';

    final t = await getToken();
    if (t != null && t.isNotEmpty) {
      // ✅ Django REST Framework TokenAuthentication
      h['Authorization'] = 'Token $t';
    }
    return h;
  }

  Exception _err(http.Response res, String prefix) {
    final body = res.body;
    return Exception('$prefix failed: ${res.statusCode} $body');
    }

  // ---------------- AUTH ----------------

  Future<String> login(String username, String password) async {
    final res = await http.post(
      ApiConfig.uri('/auth/login'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 200) throw _err(res, 'Login');

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = (data['token'] ?? data['key'] ?? data['auth_token'] ?? '').toString();
    if (token.isEmpty) {
      throw Exception('Login failed: token missing in response: ${res.body}');
    }
    await setToken(token);
    return token;
  }

  Future<String> register(String username, String password) async {
    final res = await http.post(
      ApiConfig.uri('/auth/register'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 200 && res.statusCode != 201) throw _err(res, 'Register');

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = (data['token'] ?? data['key'] ?? data['auth_token'] ?? '').toString();

    // بعض backends يرجعوا token مباشرة، بعضهم لا.
    if (token.isNotEmpty) {
      await setToken(token);
      return token;
    }

    // إذا ما رجّعش token: نخليها تنجح وتعمل login بعد
    return '';
  }

  Future<void> logout() async {
    await setToken(null);
  }

  // ---------------- TASKS ----------------

  Future<List<Task>> fetchTasks() async {
    final res = await http.get(
      ApiConfig.uri('/tasks'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Fetch tasks');

    final data = jsonDecode(res.body);
    final list = (data is List) ? data : (data['results'] ?? []);
    return (list as List).map((e) => Task.fromJson(e)).toList();
  }

  Future<Task> createTask({
    required String title,
    String? description,
    String priority = 'low',
    String status = 'todo',
  }) async {
    final res = await http.post(
      ApiConfig.uri('/tasks'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({
        'title': title,
        'description': description,
        'priority': priority,
        'status': status,
      }),
    );
    if (res.statusCode != 201 && res.statusCode != 200) throw _err(res, 'Create task');
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<Task> updateTask(Task task) async {
    final res = await http.put(
      ApiConfig.uri('/tasks/${task.id}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(task.toJson()),
    );
    if (res.statusCode != 200) throw _err(res, 'Update task');
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteTask(int id) async {
    final res = await http.delete(
      ApiConfig.uri('/tasks/$id'),
      headers: await _headers(),
    );
    if (res.statusCode != 204 && res.statusCode != 200) throw _err(res, 'Delete task');
  }

  // ---------------- AI ACTIONS ----------------

  Future<List<AiActionRequest>> fetchAiActions() async {
    final res = await http.get(
      ApiConfig.uri('/ai-actions'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Fetch AI actions');

    final data = jsonDecode(res.body);
    final list = (data is List) ? data : (data['results'] ?? []);
    return (list as List).map((e) => AiActionRequest.fromJson(e)).toList();
  }

  Future<AiActionRequest> approveAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/approve'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Approve');
    return AiActionRequest.fromJson(jsonDecode(res.body));
  }

  Future<AiActionRequest> rejectAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/reject'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Reject');
    return AiActionRequest.fromJson(jsonDecode(res.body));
  }

  Future<AiActionRequest> executeAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/execute'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Execute');
    return AiActionRequest.fromJson(jsonDecode(res.body));
  }

  Future<AiActionRequest> rollbackAiAction(int id) async {
    final res = await http.post(
      ApiConfig.uri('/ai-actions/$id/rollback'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) throw _err(res, 'Rollback');
    return AiActionRequest.fromJson(jsonDecode(res.body));
  }
}
