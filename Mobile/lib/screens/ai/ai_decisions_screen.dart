import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ai_messages.dart';
import '../../core/snack.dart';
import '../../models/ai_action_request.dart';
import '../../providers/ai_action_provider.dart';
import '../../providers/auth_provider.dart';

enum _AiFilter { pending, history, all }

class AiDecisionsScreen extends StatefulWidget {
  const AiDecisionsScreen({super.key});

  @override
  State<AiDecisionsScreen> createState() => _AiDecisionsScreenState();
}

class _AiDecisionsScreenState extends State<AiDecisionsScreen> {
  static const _accent = Color(0xFFA855F7);
  _AiFilter _filter = _AiFilter.pending;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AiActionProvider>().refresh();
    });
  }

  List<AiActionRequest> _applyFilter(List<AiActionRequest> all) {
    return all.where((it) {
      final s = it.status.toLowerCase();
      if (_filter == _AiFilter.all) return true;
      final isPending = s == 'pending' || s == 'requested';
      if (_filter == _AiFilter.pending) return isPending;
      return !isPending; // history
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AiActionProvider>();
    final all = provider.items;
    final filtered = _applyFilter(all);

    final pendingCount = all.where((e) {
      final s = e.status.toLowerCase();
      return s == 'pending' || s == 'requested';
    }).length;
    final historyCount = all.length - pendingCount;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('AI Assistant'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<_AiFilter>(
            tooltip: 'Filter',
            initialValue: _filter,
            onSelected: (v) => setState(() => _filter = v),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _AiFilter.pending,
                child: Text('AI Decisions (Pending)'),
              ),
              PopupMenuItem(
                value: _AiFilter.history,
                child: Text('AI History'),
              ),
              PopupMenuItem(
                value: _AiFilter.all,
                child: Text('All'),
              ),
            ],
            color: const Color(0xFF1F1F1F),
            icon: const Icon(Icons.tune, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (!context.mounted) return;
              Snack.ok(context, 'Logged out ✅');
              Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
            },
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _accent,
        backgroundColor: Colors.black,
        onRefresh: () => context.read<AiActionProvider>().refresh(),
        child: provider.loading
            ? const Center(
                child: CircularProgressIndicator(color: _accent),
              )
            : provider.error != null
                ? ListView(
                    children: [
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          'AI error: ${provider.error}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () =>
                              context.read<AiActionProvider>().refresh(),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                          ),
                          child: const Text('Retry'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      _topInfoCard(
                        context,
                        pendingCount: pendingCount,
                        historyCount: historyCount,
                      ),
                      const SizedBox(height: 10),
                      _filterChipsRow(),
                      const SizedBox(height: 10),
                      if (filtered.isEmpty) _emptyState(context),
                      ...filtered.map((it) => _aiCard(context, it)).toList(),
                      const SizedBox(height: 80),
                    ],
                  ),
      ),
    );
  }

  Widget _darkCard({EdgeInsets? margin, required Widget child}) {
    return Card(
      margin: margin,
      color: const Color(0xFF1A1A1A),
      elevation: 6,
      shadowColor: const Color(0x33000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0x22FFFFFF)),
      ),
      child: child,
    );
  }

  Widget _topInfoCard(BuildContext context,
      {required int pendingCount, required int historyCount}) {
    return _darkCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.smart_toy_outlined, color: _accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'AI Decisions\nكل request من AI يطلب approval قبل التنفيذ ✅',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Pending: $pendingCount',
                    style: const TextStyle(color: Colors.white)),
                Text('History: $historyCount',
                    style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChipsRow() {
    ChoiceChip chip(String label, _AiFilter f) {
      final selected = _filter == f;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = f),
        labelStyle: TextStyle(
          color: selected ? Colors.black : Colors.white70,
          fontWeight: FontWeight.w600,
        ),
        selectedColor: _accent,
        backgroundColor: const Color(0xFF1A1A1A),
        side: const BorderSide(color: Color(0x22FFFFFF)),
      );
    }

    return Row(
      children: [
        chip('Pending', _AiFilter.pending),
        const SizedBox(width: 8),
        chip('History', _AiFilter.history),
        const SizedBox(width: 8),
        chip('All', _AiFilter.all),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    return _darkCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'ما فمّاش AI Decisions توا.',
              style: TextStyle(color: Colors.white),
            ),
            SizedBox(height: 6),
            Text(
              'باش يتولدوا requests لازم webhook /api/webhooks/task-event يتحط (مثلاً عبر n8n) وقت يصير event على task.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aiCard(BuildContext context, AiActionRequest item) {
    final s = item.status.toLowerCase();
    final isPending = s == 'pending' || s == 'requested';

    return _darkCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bolt_outlined, color: _accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _statusChip(item.status),
              ],
            ),
            const SizedBox(height: 8),
            if (item.createdAt != null)
              Text('📅 ${item.createdAt}',
                  style: const TextStyle(color: Colors.white60)),
            if (item.reason != null && item.reason!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(item.reason!,
                  style: const TextStyle(color: Colors.white70)),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: isPending ? () => _approve(item.id) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('Approve'),
                ),
                OutlinedButton.icon(
                  onPressed: isPending ? () => _reject(item.id) : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      (!isPending && s != 'rejected') ? () => _execute(item.id) : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Execute'),
                ),
                OutlinedButton.icon(
                  onPressed: (s == 'executed') ? () => _rollback(item.id) : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  icon: const Icon(Icons.undo),
                  label: const Text('Rollback'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final s = status.toLowerCase();
    String label = status.toUpperCase();
    IconData icon = Icons.hourglass_top;
    Color color = Colors.white70;

    if (s == 'approved') {
      icon = Icons.check_circle_outline;
      color = Colors.greenAccent;
    } else if (s == 'rejected') {
      icon = Icons.cancel_outlined;
      color = Colors.redAccent;
    } else if (s == 'executed') {
      icon = Icons.play_circle_outline;
      color = _accent;
    } else if (s == 'rolled_back' || s == 'rollback') {
      icon = Icons.undo;
      label = 'ROLLED_BACK';
      color = Colors.orangeAccent;
    } else if (s == 'pending' || s == 'requested') {
      icon = Icons.hourglass_top;
      label = 'PENDING';
      color = Colors.white70;
    }

    return Chip(
      backgroundColor: const Color(0xFF121212),
      side: const BorderSide(color: Color(0x22FFFFFF)),
      avatar: Icon(icon, size: 18, color: color),
      label: Text(label, style: const TextStyle(color: Colors.white)),
    );
  }

  Future<void> _approve(int id) async {
    try {
      await context.read<AiActionProvider>().approve(id);
      if (!mounted) return;
      Snack.ok(context, AiMessages.aiApproved());
    } catch (e) {
      if (!mounted) return;
      Snack.err(context, AiMessages.friendlyError(e));
    }
  }

  Future<void> _reject(int id) async {
    try {
      await context.read<AiActionProvider>().reject(id);
      if (!mounted) return;
      Snack.ok(context, AiMessages.aiRejected());
    } catch (e) {
      if (!mounted) return;
      Snack.err(context, AiMessages.friendlyError(e));
    }
  }

  Future<void> _execute(int id) async {
    try {
      await context.read<AiActionProvider>().execute(id);
      if (!mounted) return;
      Snack.ok(context, AiMessages.aiExecuted());
    } catch (e) {
      if (!mounted) return;
      Snack.err(context, AiMessages.friendlyError(e));
    }
  }

  Future<void> _rollback(int id) async {
    try {
      await context.read<AiActionProvider>().rollback(id);
      if (!mounted) return;
      Snack.ok(context, AiMessages.aiRolledBack());
    } catch (e) {
      if (!mounted) return;
      Snack.err(context, AiMessages.friendlyError(e));
    }
  }
}
