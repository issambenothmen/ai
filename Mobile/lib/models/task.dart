class Task {
  final int id;
  final String title;
  final String description;
  final String status; // todo / doing / done
  final String priority;

  // override fields
  final bool isOverridden;
  final String? overrideReason;
  final String? overriddenByUsername;
  final DateTime? overriddenAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.isOverridden,
    this.overrideReason,
    this.overriddenByUsername,
    this.overriddenAt,
  });

  // =====================
  // FROM JSON
  // =====================
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'todo',
      priority: json['priority'] ?? 'medium',
      isOverridden: json['is_overridden'] ?? false,
      overrideReason: json['override_reason'],
      overriddenByUsername: json['overridden_by_username'],
      overriddenAt: json['overridden_at'] != null
          ? DateTime.parse(json['overridden_at'])
          : null,
    );
  }

  // =====================
  // TO JSON (PATCH)
  // =====================
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'is_overridden': isOverridden,
      'override_reason': overrideReason,
    };
  }

  // =====================
  // COPY WITH (🔥 المهم)
  // =====================
  Task copyWith({
    String? title,
    String? description,
    String? status,
    String? priority,
    bool? isOverridden,
    String? overrideReason,
    String? overriddenByUsername,
    DateTime? overriddenAt,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      isOverridden: isOverridden ?? this.isOverridden,
      overrideReason: overrideReason ?? this.overrideReason,
      overriddenByUsername:
          overriddenByUsername ?? this.overriddenByUsername,
      overriddenAt: overriddenAt ?? this.overriddenAt,
    );
  }
}
