import 'package:flutter/material.dart';
import '../models/task.dart';
import 'task_list_item.dart';

class TaskList extends StatelessWidget {
  const TaskList({super.key, required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black, // 🖤 background
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        itemCount: tasks.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (ctx, index) {
          return TaskListItem(task: tasks[index]);
        },
      ),
    );
  }
}
