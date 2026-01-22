import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../tabs/all_tasks.dart';
import '../tabs/completed_tasks.dart';
import '../tabs/incomplete_tasks.dart';
import 'add_todo.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _inited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_inited) {
      // يجيب tasks أول مرة
      context.read<TaskProvider>().init();
      _inited = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Todos'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await context.read<AuthProvider>().logout();
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Completed'),
              Tab(text: 'Incomplete'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AllTasks(),
            CompletedTasks(),
            IncompleteTasks(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddTodoScreen()),
            );
            // بعد ما تزيد task رجّع list
            if (mounted) {
              context.read<TaskProvider>().refresh();
            }
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
