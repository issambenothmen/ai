import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/token_store.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _tasks = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final res = await widget.api.get('/tasks');

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      setState(() {
        _tasks = (data is List) ? data : [];
        _loading = false;
      });
      return;
    }

    if (res.statusCode == 401) {
      // token ضاع ولا مش مبعوث
      await TokenStore.clear();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/login');
      return;
    }

    setState(() {
      _error = 'GET /tasks failed: ${res.statusCode} ${res.body}';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_error != null)
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = _tasks[i] as Map<String, dynamic>;
                    final title = (t['title'] ?? '').toString();
                    final status = (t['status'] ?? '').toString();
                    final priority = (t['priority'] ?? '').toString();

                    return Card(
                      child: ListTile(
                        title: Text(title),
                        subtitle: Text('Status: $status • Priority: $priority'),
                      ),
                    );
                  },
                ),
    );
  }
}
