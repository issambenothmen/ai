import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/task_provider.dart';
import '../widgets/task_list.dart';

class AllTasks extends StatelessWidget {
  const AllTasks({super.key});

  static const _accent = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black, // 🖤 background
      child: Consumer<TaskProvider>(
        builder: (_, provider, __) {
          final list = provider.visibleTasks;

          if (provider.isFetching) {
            return const Center(
              child: CircularProgressIndicator(
                color: _accent, // 🟣
              ),
            );
          }

          if (list.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'No tasks.',
                    style: TextStyle(
                      color: Colors.white70, // 🤍
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            );
          }

          return RefreshIndicator(
            color: _accent,
            backgroundColor: Colors.black,
            onRefresh: provider.refresh,
            child: TaskList(tasks: list),
          );
        },
      ),
    );
  }
}
