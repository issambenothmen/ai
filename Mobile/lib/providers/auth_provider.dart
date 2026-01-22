import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api;

  AuthProvider(this._api) {
    _bootstrap();
  }

  String? token;
  bool isLoading = false;
  String? error;

  bool get isAuthed => token != null && token!.isNotEmpty;

  Future<void> _bootstrap() async {
    // Restore token (if any) so user stays logged-in after restart.
    try {
      isLoading = true;
      notifyListeners();
      token = await _api.loadSavedToken();
    } catch (_) {
      // ignore
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // init() ماعادش لازم (bootstrap يصير وحدو)

  Future<void> login(String username, String password) async {
    error = null;
    isLoading = true;
    notifyListeners();
    try {
      token = await _api.login(username: username, password: password);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> register(String username, String password) async {
    error = null;
    isLoading = true;
    notifyListeners();
    try {
      final t = await _api.register(username: username, password: password);
      if (t.isNotEmpty) token = t;
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _api.logout();
    token = null;
    notifyListeners();
  }
}
