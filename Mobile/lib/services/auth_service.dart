import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_config.dart';

class AuthService {
  Future<String> login(String username, String password) async {
    final res = await http.post(
      ApiConfig.uri('/auth/login'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 200) {
      throw Exception('Login failed: ${res.statusCode} ${res.body}');
    }

    final data = jsonDecode(res.body);
    final token = data['token'];
    if (token == null) throw Exception('Login response missing token');
    return token.toString();
  }

  Future<String> register(String username, String password) async {
    final res = await http.post(
      ApiConfig.uri('/auth/register'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception('Register failed: ${res.statusCode} ${res.body}');
    }

    final data = jsonDecode(res.body);
    final token = data['token'];
    if (token == null) throw Exception('Register response missing token');
    return token.toString();
    }
}
