import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ai_messages.dart';
import '../../core/snack.dart';
import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../providers/auth_provider.dart';

enum _Filter { all, incomplete, complete }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  static const _accent = Color(0xFFA855F7);

  final _title = TextEditingController();
  final _desc = TextEditingController();
  String _priority = 'medium';
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().refresh();
    });
  }

  List<Task> _filtered(TaskProvider p) {
    switch (_filter) {
      case _Filter.incomplete:
        return p.incompleteTasks;
      case _Filter.complete:
        return p.completedTasks;
      case _Filter.all:
      default:
        return p.tasks;
    }
  }

  Future<void> _openAddDialog() async {
    _title.clear();
    _desc.clear();
    _priority = 'medium';

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF151515),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add task', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desc,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Description'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _priority,
              dropdownColor: const Color(0xFF1F1F1F),
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('Priority'),
              onChanged: (v) => _priority = v ?? 'medium',
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Low')),
                DropdownMenuItem(value: 'medium', child: Text('Medium')),
                DropdownMenuItem(value: 'high', child: Text('High')),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (_title.text.trim().isEmpty) {
                Snack.err(context, AiMessages.requiredField('title'));
                return;
              }
              await context.read<TaskProvider>().addTask(
                    title: _title.text.trim(),
                    description: _desc.text.trim(),
                    priority: _priority,
                  );
              if (!mounted) return;
              Snack.ok(context, AiMessages.taskAdded());
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFF121212),
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accent, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final list = _filtered(provider);

    return Stack(
      children: [
        Container(
          color: Colors.black,
          child: Column(
            children: [
              _Header(
                filter: _filter,
                total: provider.tasks.length,
                incomplete: provider.incompleteCount,
                complete: provider.completedCount,
                onChange: (f) => setState(() => _filter = f),
              ),
              const Divider(color: Color(0x22FFFFFF)),
              Expanded(
                child: provider.loading
                    ? const Center(
                        child: CircularProgressIndicator(color: _accent),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 14),
                        itemBuilder: (_, i) =>
                            _TaskCard(task: list[i], accent: _accent),
                      ),
              ),
            ],
          ),
        ),

        // FAB
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            backgroundColor: _accent,
            onPressed: _openAddDialog,
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

/* ================= HEADER ================= */

class _Header extends StatelessWidget {
  final _Filter filter;
  final int total;
  final int incomplete;
  final int complete;
  final ValueChanged<_Filter> onChange;

  const _Header({
    required this.filter,
    required this.total,
    required this.incomplete,
    required this.complete,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(
            'All: $total   Incomplete: $incomplete   Complete: $complete',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          SegmentedButton<_Filter>(
            segments: const [
              ButtonSegment(value: _Filter.all, label: Text('All')),
              ButtonSegment(value: _Filter.incomplete, label: Text('Incomplete')),
              ButtonSegment(value: _Filter.complete, label: Text('Complete')),
            ],
            selected: <_Filter>{filter},
            onSelectionChanged: (s) => onChange(s.first),
          ),
        ],
      ),
    );
  }
}

/* ================= TASK CARD (WITH SHADOW) ================= */

class _TaskCard extends StatelessWidget {
  final Task task;
  final Color accent;

  const _TaskCard({required this.task, required this.accent});

  @override
  Widget build(BuildContext context) {
    final done = task.status == 'done';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x22FFFFFF)),
        boxShadow: [
          BoxShadow(
            color: done
                ? Colors.greenAccent.withOpacity(0.25)
                : accent.withOpacity(0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconButton(
              icon: Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? Colors.greenAccent : Colors.white70,
              ),
              onPressed: () {
                context.read<TaskProvider>().toggleDone(task);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      decoration:
                          done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (task.description != null &&
                      task.description!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      task.description!,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Priority: ${task.priority}',
                    style: const TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
