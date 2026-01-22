import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ai_messages.dart';
import '../../core/snack.dart';
import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../providers/auth_provider.dart';

enum _Filter { all, incomplete, complete }

// ===== COLORS =====
const Color kBg = Colors.black;
const Color kSurface = Color(0xFF111111);
const Color kSurface2 = Color(0xFF151515);
const Color kBorder = Color(0xFF2A2A2A);
const Color kText2 = Color(0xFFEDEDED);
const Color kAccent = Color(0xFFA855F7);

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();

  // ✅ NEW: extra fields for Django model
  final _specialiteIdCtrl = TextEditingController(); // optional FK id
  final _sharedWithCtrl = TextEditingController(); // optional: "1,2,3"

  String _priority = 'medium';
  String _status = 'todo';
  DateTime? _dateDebut;
  DateTime? _dateFin;

  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().refresh();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _specialiteIdCtrl.dispose();
    _sharedWithCtrl.dispose();
    super.dispose();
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

  InputDecoration _input(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: kText2),
      filled: true,
      fillColor: kSurface2,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kAccent, width: 1.5),
      ),
    );
  }

  // ✅ helper: parse "1,2,3" => [1,2,3]
  List<int> _parseIds(String s) {
    final parts = s
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final ids = <int>[];
    for (final p in parts) {
      final v = int.tryParse(p);
      if (v != null) ids.add(v);
    }
    return ids;
  }

  Future<DateTime?> _pickDateOnly(BuildContext context, DateTime? initial) async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: initial ?? DateTime.now(),
    );
    return d;
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '-';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$y-$m-$day $hh:$mm';
    }

  Future<void> _openAddDialog() async {
    _title.clear();
    _desc.clear();
    _specialiteIdCtrl.clear();
    _sharedWithCtrl.clear();

    _priority = 'medium';
    _status = 'todo';
    _dateDebut = null;
    _dateFin = null;

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: kSurface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Add task',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _title,
                  style: const TextStyle(color: Colors.white),
                  decoration: _input('Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _desc,
                  style: const TextStyle(color: Colors.white),
                  decoration: _input('Description'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _priority,
                  dropdownColor: kSurface,
                  style: const TextStyle(color: Colors.white),
                  iconEnabledColor: Colors.white,
                  decoration: _input('Priority'),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                  ],
                  onChanged: (v) => setDialogState(() => _priority = v ?? 'medium'),
                ),
                const SizedBox(height: 10),

                // ✅ NEW: status
                DropdownButtonFormField<String>(
                  value: _status,
                  dropdownColor: kSurface,
                  style: const TextStyle(color: Colors.white),
                  iconEnabledColor: Colors.white,
                  decoration: _input('Status'),
                  items: const [
                    DropdownMenuItem(value: 'todo', child: Text('Todo')),
                    DropdownMenuItem(value: 'doing', child: Text('Doing')),
                    DropdownMenuItem(value: 'done', child: Text('Done')),
                  ],
                  onChanged: (v) => setDialogState(() => _status = v ?? 'todo'),
                ),

                const SizedBox(height: 10),

                // ✅ NEW: dates
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await _pickDateOnly(dialogCtx, _dateDebut);
                          if (d != null) {
                            // keep current time
                            final now = DateTime.now();
                            setDialogState(() {
                              _dateDebut = DateTime(d.year, d.month, d.day, now.hour, now.minute);
                              // optional: if date_fin < date_debut reset it
                              if (_dateFin != null && _dateFin!.isBefore(_dateDebut!)) {
                                _dateFin = null;
                              }
                            });
                          }
                        },
                        child: Text(
                          _dateDebut == null ? 'Date debut' : _fmtDate(_dateDebut),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await _pickDateOnly(dialogCtx, _dateFin ?? _dateDebut);
                          if (d != null) {
                            final now = DateTime.now();
                            setDialogState(() {
                              _dateFin = DateTime(d.year, d.month, d.day, now.hour, now.minute);
                            });
                          }
                        },
                        child: Text(
                          _dateFin == null ? 'Date fin' : _fmtDate(_dateFin),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // ✅ OPTIONAL: specialite id
                TextField(
                  controller: _specialiteIdCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: _input('Specialite ID (optional)'),
                ),

                const SizedBox(height: 10),

                // ✅ OPTIONAL: shared_with ids
                TextField(
                  controller: _sharedWithCtrl,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(color: Colors.white),
                  decoration: _input('Shared with IDs: 2,5,7 (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel', style: TextStyle(color: kText2)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final title = _title.text.trim();
                if (title.isEmpty) {
                  Snack.err(context, AiMessages.requiredField('title'));
                  return;
                }

                // parse optional fields
                final specialiteId = int.tryParse(_specialiteIdCtrl.text.trim());
                final sharedIds = _parseIds(_sharedWithCtrl.text);

                // basic date validation
                if (_dateDebut != null && _dateFin != null && _dateFin!.isBefore(_dateDebut!)) {
                  Snack.err(context, 'date_fin must be after date_debut');
                  return;
                }

                try {
                  await context.read<TaskProvider>().addTask(
                        title: title,
                        description: _desc.text.trim(),
                        priority: _priority,
                        status: _status,
                        specialiteId: specialiteId,
                        dateDebut: _dateDebut,
                        dateFin: _dateFin,
                        sharedWithUserIds: sharedIds.isEmpty ? null : sharedIds,
                      );

                  if (!mounted) return;
                  Snack.ok(context, AiMessages.taskAdded());
                  Navigator.pop(dialogCtx);
                } catch (e) {
                  if (!mounted) return;
                  Snack.err(context, AiMessages.friendlyError(e));
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final list = _filtered(provider);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: provider.loading
                ? null
                : () async {
                    await context.read<TaskProvider>().refresh();
                  },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => Navigator.pushNamed(context, '/chat'),
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.pushNamed(context, '/ai'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        onPressed: _openAddDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _Header(
            filter: _filter,
            total: provider.tasks.length,
            incomplete: provider.incompleteCount,
            complete: provider.completedCount,
            onChange: (f) => setState(() => _filter = f),
          ),
          const Divider(color: Color(0xFF222222)),
          Expanded(
            child: provider.loading
                ? const Center(
                    child: CircularProgressIndicator(color: kAccent),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _TaskCard(task: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

// ================= HEADER (CENTERED) =================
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Center(
            child: Text(
              'All: $total   Incomplete: $incomplete   Complete: $complete',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: SegmentedButton<_Filter>(
              segments: const [
                ButtonSegment(value: _Filter.all, label: Text('All')),
                ButtonSegment(value: _Filter.incomplete, label: Text('Incomplete')),
                ButtonSegment(value: _Filter.complete, label: Text('Complete')),
              ],
              selected: <_Filter>{filter},
              onSelectionChanged: (s) => onChange(s.first),
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((s) {
                  if (s.contains(WidgetState.selected)) {
                    return kAccent.withOpacity(0.25);
                  }
                  return kSurface;
                }),
                foregroundColor: WidgetStateProperty.all(Colors.white),
                side: WidgetStateProperty.all(const BorderSide(color: kBorder)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= TASK CARD ==========
class _TaskCard extends StatelessWidget {
  final Task task;
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final done = task.status == 'done';

    return Card(
      color: kSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),

        // ✅ tap يبدّل DONE فقط
        onTap: () {
          context.read<TaskProvider>().toggleComplete(task.id, !done);
        },

        // ✅ long press يعمل OVERRIDE
        onLongPress: () {
          context.read<TaskProvider>().overrideTask(
                task.id,
                "override from flutter",
              );
        },

        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: kAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        color: Colors.white,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (task.description.isNotEmpty)
                      Text(task.description, style: const TextStyle(color: kText2)),
                    const SizedBox(height: 6),
                    Text(
                      'Priority: ${task.priority}',
                      style: const TextStyle(color: kAccent),
                    ),

                    // ✅ override info
                    if (task.isOverridden) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Overridden by: ${task.overriddenByUsername ?? "-"}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        'Overridden at: ${task.overriddenAt?.toIso8601String() ?? "-"}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),

              // ✅ override button
              IconButton(
                tooltip: 'Override',
                icon: const Icon(Icons.warning_amber_rounded, color: kAccent),
                onPressed: () {
                  context.read<TaskProvider>().overrideTask(task.id, "override from flutter");
                },
              ),

              // ✅ clear override
              if (task.isOverridden)
                IconButton(
                  tooltip: 'Clear override',
                  icon: const Icon(Icons.undo, color: Colors.white70),
                  onPressed: () {
                    context.read<TaskProvider>().clearOverride(task.id);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
