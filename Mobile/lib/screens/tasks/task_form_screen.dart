import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  static const _accent = Color(0xFFA855F7);

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();

  String _priority = 'low';
  String _status = 'todo';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: const Color(0xFF121212),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await ApiService.instance.createTask(
        title: _title.text.trim(),
        description: _description.text.trim(),
        priority: _priority,
        status: _status,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Add task'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text(
                "Create task",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _title,
                style: const TextStyle(color: Colors.white),
                cursorColor: _accent,
                decoration: _inputDeco('Title', hint: 'مثال: Finish report'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title required' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 6,
                style: const TextStyle(color: Colors.white),
                cursorColor: _accent,
                decoration: _inputDeco('Description', hint: 'شنوة يلزم يتعمل؟'),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _priority,
                dropdownColor: const Color(0xFF1F1F1F),
                style: const TextStyle(color: Colors.white),
                iconEnabledColor: Colors.white,
                decoration: _inputDeco('Priority'),
                items: const [
                  DropdownMenuItem(
                    value: 'low',
                    child: Text('Low', style: TextStyle(color: Colors.white)),
                  ),
                  DropdownMenuItem(
                    value: 'medium',
                    child: Text('Medium', style: TextStyle(color: Colors.white)),
                  ),
                  DropdownMenuItem(
                    value: 'high',
                    child: Text('High', style: TextStyle(color: Colors.white)),
                  ),
                ],
                onChanged: (v) => setState(() => _priority = v ?? 'low'),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _status,
                dropdownColor: const Color(0xFF1F1F1F),
                style: const TextStyle(color: Colors.white),
                iconEnabledColor: Colors.white,
                decoration: _inputDeco('Status'),
                items: const [
                  DropdownMenuItem(
                    value: 'todo',
                    child: Text('Todo', style: TextStyle(color: Colors.white)),
                  ),
                  DropdownMenuItem(
                    value: 'in_progress',
                    child: Text('In progress', style: TextStyle(color: Colors.white)),
                  ),
                  DropdownMenuItem(
                    value: 'done',
                    child: Text('Done', style: TextStyle(color: Colors.white)),
                  ),
                ],
                onChanged: (v) => setState(() => _status = v ?? 'todo'),
              ),
              const SizedBox(height: 20),

              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _accent.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _saving ? 'Saving...' : 'Save',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
