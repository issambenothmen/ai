import 'package:flutter/foundation.dart';
import '../models/ai_action_request.dart';
import '../services/api_service.dart';

class AiActionProvider extends ChangeNotifier {
  final ApiService _api;
  AiActionProvider(this._api);

  List<AiActionRequest> items = [];
  bool loading = false;
  String? error;

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await _api.fetchAiActions();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> approve(int id) async {
    await _api.approveAiAction(id);
    await refresh();
  }

  Future<void> reject(int id) async {
    await _api.rejectAiAction(id);
    await refresh();
  }

  Future<void> execute(int id) async {
    await _api.executeAiAction(id);
    await refresh();
  }

  Future<void> rollback(int id) async {
    await _api.rollbackAiAction(id);
    await refresh();
  }
}
