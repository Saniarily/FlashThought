class ThoughtRecord {
  final String id;
  String text; // mutable — user can edit
  final DateTime timestamp;
  String? topic;
  List<String> keywords;
  String? category;
  String? emotionalTone;
  String? summary;
  String? parentDocId;
  String? aiSuggestion;
  String status; // 'raw' | 'analyzed' | 'merged'

  // New fields for task management & completion
  DateTime? deadline; // user-set DDL
  DateTime? completedAt; // when user marked as done
  bool isCompleted; // completion flag
  int sortOrder; // manual sort order within a document

  ThoughtRecord({
    required this.id,
    required this.text,
    required this.timestamp,
    this.topic,
    List<String>? keywords,
    this.category,
    this.emotionalTone,
    this.summary,
    this.parentDocId,
    this.aiSuggestion,
    this.status = 'raw',
    this.deadline,
    this.completedAt,
    this.isCompleted = false,
    this.sortOrder = 0,
  }) : keywords = keywords ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'topic': topic,
      'keywords': keywords,
      'category': category,
      'emotionalTone': emotionalTone,
      'summary': summary,
      'parentDocId': parentDocId,
      'aiSuggestion': aiSuggestion,
      'status': status,
      'deadline': deadline?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'isCompleted': isCompleted,
      'sortOrder': sortOrder,
    };
  }

  factory ThoughtRecord.fromMap(Map<dynamic, dynamic> map) {
    return ThoughtRecord(
      id: map['id'] as String,
      text: map['text'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      topic: map['topic'] as String?,
      keywords: (map['keywords'] as List?)?.cast<String>() ?? [],
      category: map['category'] as String?,
      emotionalTone: map['emotionalTone'] as String?,
      summary: map['summary'] as String?,
      parentDocId: map['parentDocId'] as String?,
      aiSuggestion: map['aiSuggestion'] as String?,
      status: map['status'] as String? ?? 'raw',
      deadline: map['deadline'] != null
          ? DateTime.tryParse(map['deadline'] as String)
          : null,
      completedAt: map['completedAt'] != null
          ? DateTime.tryParse(map['completedAt'] as String)
          : null,
      isCompleted: map['isCompleted'] as bool? ?? false,
      sortOrder: map['sortOrder'] as int? ?? 0,
    );
  }

  String get categoryEmoji {
    switch (category) {
      case 'work':
        return '\u{1F4BC}';
      case 'life':
        return '\u{1F3E0}';
      case 'idea':
        return '\u{1F4A1}';
      case 'learning':
        return '\u{1F4DA}';
      case 'project':
        return '\u{1F680}';
      case 'reflection':
        return '\u{1FA9E}';
      default:
        return '\u{1F4AD}';
    }
  }

  String get categoryLabel {
    switch (category) {
      case 'work':
        return '\u5DE5\u4F5C';
      case 'life':
        return '\u751F\u6D3B';
      case 'idea':
        return '\u7075\u611F';
      case 'learning':
        return '\u5B66\u4E60';
      case 'project':
        return '\u9879\u76EE';
      case 'reflection':
        return '\u601D\u8003';
      default:
        return '\u968F\u8BB0';
    }
  }

  String get formattedTime {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    if (diff.inMinutes < 1) return '\u521A\u521A';
    if (diff.inMinutes < 60) return '${diff.inMinutes}\u5206\u949F\u524D';
    if (diff.inHours < 24) return '${diff.inHours}\u5C0F\u65F6\u524D';
    if (diff.inDays < 7) return '${diff.inDays}\u5929\u524D';
    return '${timestamp.month}/${timestamp.day}';
  }

  /// Days until deadline (null if no deadline)
  int? get daysUntilDeadline {
    if (deadline == null) return null;
    return deadline!.difference(DateTime.now()).inDays;
  }

  /// Whether deadline is within 2 days (urgent)
  bool get isUrgent {
    if (deadline == null || isCompleted) return false;
    final days = deadline!.difference(DateTime.now()).inDays;
    return days <= 2;
  }

  /// Whether deadline has passed
  bool get isOverdue {
    if (deadline == null || isCompleted) return false;
    return deadline!.isBefore(DateTime.now());
  }
}
