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

  InputDecoration _inputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: const Color(0xFF121212),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white),
        borderRadius: BorderRadius.circular(14),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: _accent, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.redAccent),
        borderRadius: BorderRadius.circular(14),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
    );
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
              cursorColor: _accent,
              decoration: _inputDeco('Title', hint: 'مثال: Finish report'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desc,
              style: const TextStyle(color: Colors.white),
              cursorColor: _accent,
              decoration: _inputDeco('Description', hint: 'شنوة يلزم يتعمل؟'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _priority,
              dropdownColor: const Color(0xFF1F1F1F),
              style: const TextStyle(color: Colors.white),
              iconEnabledColor: Colors.white,
              onChanged: (v) => _priority = v ?? 'medium',
              decoration: _inputDeco('Priority'),
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Low', style: TextStyle(color: Colors.white))),
                DropdownMenuItem(value: 'medium', child: Text('Medium', style: TextStyle(color: Colors.white))),
                DropdownMenuItem(value: 'high', child: Text('High', style: TextStyle(color: Colors.white))),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: Colors.white70),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              final title = _title.text.trim();
              if (title.isEmpty) {
                Snack.err(context, AiMessages.requiredField('title'));
                return;
              }
              try {
                await context.read<TaskProvider>().addTask(
                      title: title,
                      description: _desc.text.trim(),
                      priority: _priority,
                    );
                if (!mounted) return;
                Snack.ok(context, AiMessages.taskAdded());
                Navigator.pop(context);
              } catch (e) {
                if (!mounted) return;
                Snack.err(context, AiMessages.friendlyError(e));
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final list = _filtered(provider);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Tasks'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: provider.loading
                ? null
                : () async {
                    try {
                      await context.read<TaskProvider>().refresh();
                      if (context.mounted) Snack.ok(context, 'Updated ✅');
                    } catch (e) {
                      if (context.mounted) Snack.err(context, AiMessages.friendlyError(e));
                    }
                  },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'ChatBot',
            onPressed: () => Navigator.pushNamed(context, '/chat'),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
          IconButton(
            tooltip: 'AI Decisions',
            onPressed: () => Navigator.pushNamed(context, '/ai'),
            icon: const Icon(Icons.auto_awesome),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              try {
                await context.read<AuthProvider>().logout();
                if (context.mounted) {
                  Snack.ok(context, 'Logged out ✅');
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                }
              } catch (e) {
                if (context.mounted) Snack.err(context, AiMessages.friendlyError(e));
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        onPressed: _openAddDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _Header(
            accent: _accent,
            filter: _filter,
            total: provider.tasks.length,
            incomplete: provider.incompleteCount,
            complete: provider.completedCount,
            onChange: (f) => setState(() => _filter = f),
          ),
          const Divider(height: 1, color: Color(0x22FFFFFF)),
          Expanded(
            child: Builder(
              builder: (_) {
                if (provider.loading) {
                  return const Center(child: CircularProgressIndicator(color: _accent));
                }
                if (provider.error != null) {
                  return Center(
                    child: Text(
                      AiMessages.friendlyError(provider.error!),
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      _filter == _Filter.complete
                          ? 'No completed tasks yet'
                          : _filter == _Filter.incomplete
                              ? 'No incomplete tasks 🎉'
                              : 'No tasks yet',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _TaskCard(accent: _accent, task: list[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Color accent;
  final _Filter filter;
  final int total;
  final int incomplete;
  final int complete;
  final ValueChanged<_Filter> onChange;

  const _Header({
    required this.accent,
    required this.filter,
    required this.total,
    required this.incomplete,
    required this.complete,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'All: $total   Incomplete: $incomplete   Complete: $complete',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              const Icon(Icons.tune, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<_Filter>(
            style: ButtonStyle(
              backgroundColor: MaterialStateProperty.resolveWith((states) {
                if (states.contains(MaterialState.selected)) return accent;
                return const Color(0xFF151515);
              }),
              foregroundColor: MaterialStateProperty.resolveWith((states) {
                if (states.contains(MaterialState.selected)) return Colors.black;
                return Colors.white70;
              }),
              side: MaterialStateProperty.all(const BorderSide(color: Color(0x22FFFFFF))),
            ),
            segments: const [
              ButtonSegment(value: _Filter.all, label: Text('All'), icon: Icon(Icons.list_alt)),
              ButtonSegment(value: _Filter.incomplete, label: Text('Incomplete'), icon: Icon(Icons.timelapse)),
              ButtonSegment(value: _Filter.complete, label: Text('Complete'), icon: Icon(Icons.check_circle_outline)),
            ],
            selected: <_Filter>{filter},
            onSelectionChanged: (s) => onChange(s.first),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final Task task;
  final Color accent;
  const _TaskCard({required this.task, required this.accent});

  Color _priorityColor(String p) {
    switch (p) {
      case 'high':
        return Colors.redAccent;
      case 'low':
        return Colors.greenAccent;
      default:
        return Colors.orangeAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = task.status == 'done';

    IconData priorityIcon;
    switch (task.priority) {
      case 'high':
        priorityIcon = Icons.priority_high;
        break;
      case 'low':
        priorityIcon = Icons.low_priority;
        break;
      default:
        priorityIcon = Icons.drag_handle;
    }

    return Card(
      color: const Color(0xFF1A1A1A),
      elevation: 6,
      shadowColor: const Color(0x33000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0x22FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              icon: Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? Colors.greenAccent : Colors.white70,
              ),
              onPressed: () async {
                try {
                  await context.read<TaskProvider>().toggleDone(task);
                  if (!context.mounted) return;
                  Snack.ok(context, done ? AiMessages.taskUndone() : AiMessages.taskDone());
                } catch (e) {
                  if (!context.mounted) return;
                  Snack.err(context, AiMessages.friendlyError(e));
                }
              },
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            decoration: done ? TextDecoration.lineThrough : null,
                            decorationColor: Colors.white54,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Chip(
                        backgroundColor: const Color(0xFF121212),
                        side: const BorderSide(color: Color(0x22FFFFFF)),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          done ? 'DONE' : 'TODO',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  if (task.description != null && task.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      task.description!.trim(),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(priorityIcon, size: 18, color: _priorityColor(task.priority)),
                      const SizedBox(width: 6),
                      Text(
                        'Priority: ${task.priority}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.white70),
                        onPressed: () async {
                          try {
                            await context.read<TaskProvider>().remove(task.id);
                            if (!context.mounted) return;
                            Snack.ok(context, AiMessages.taskDeleted());
                          } catch (e) {
                            if (!context.mounted) return;
                            Snack.err(context, AiMessages.friendlyError(e));
                          }
                        },
                      ),
                    ],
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
