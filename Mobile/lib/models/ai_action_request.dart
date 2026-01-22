class AiActionRequest {
  final int id;
  final String title;
  final String status; // pending / approved / executed / rejected / rolled_back ...
  final String? reason;
  final String? createdAt;

  AiActionRequest({
    required this.id,
    required this.title,
    required this.status,
    this.reason,
    this.createdAt,
  });

  factory AiActionRequest.fromJson(dynamic json) {
    final m = json as Map<String, dynamic>;
    return AiActionRequest(
      id: (m['id'] as num).toInt(),
      // Backend returns action_type (e.g. update_task_priority)
      title: (m['title'] ?? m['action_type'] ?? m['action'] ?? 'AI Action').toString(),
      status: (m['status'] ?? 'pending').toString(),
      // Backend uses "explanation" (not "reason")
      reason: (m['reason'] ?? m['explanation'])?.toString(),
      createdAt: m['created_at']?.toString(),
    );
  }
}
