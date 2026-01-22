import 'dart:convert';
import 'package:http/http.dart' as http;
import 'token_store.dart';

class ApiClient {
  ApiClient({required this.baseUrl});

  final String baseUrl; // مثال: http://127.0.0.1:8000/api

  // =========================
  // Headers
  // =========================
  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (auth) {
      final token = await TokenStore.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Token $token'; // ✅ Django TokenAuth
      }
    }
    return headers;
  }

  // =========================
  // GET
  // =========================
  Future<http.Response> get(String path, {bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path');
    return http.get(uri, headers: await _headers(auth: auth));
  }

  // =========================
  // POST
  // =========================
  Future<http.Response> post(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    return http.post(
      uri,
      headers: await _headers(auth: auth),
      body: jsonEncode(body ?? {}),
    );
  }

  // =========================
  // PATCH
  // =========================
  Future<http.Response> patch(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    return http.patch(
      uri,
      headers: await _headers(auth: auth),
      body: jsonEncode(body ?? {}),
    );
  }

  // =========================
  // PUT
  // =========================
  Future<http.Response> put(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    return http.put(
      uri,
      headers: await _headers(auth: auth),
      body: jsonEncode(body ?? {}),
    );
  }

  // =========================
  // DELETE ✅ (المهم)
  // =========================
  Future<http.Response> delete(String path, {bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path');
    return http.delete(
      uri,
      headers: await _headers(auth: auth),
    );
  }
}
