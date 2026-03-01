class ThoughtRecord {
  final String id;
  final String text;
  final DateTime timestamp;
  String? topic;
  List<String> keywords;
  String? category;
  String? emotionalTone;
  String? summary;
  String? parentDocId;
  String? aiSuggestion; // AI-generated actionable suggestion
  String status; // 'raw' | 'analyzed' | 'merged'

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
    );
  }

  String get categoryEmoji {
    switch (category) {
      case 'work':
        return '💼';
      case 'life':
        return '🏠';
      case 'idea':
        return '💡';
      case 'learning':
        return '📚';
      case 'project':
        return '🚀';
      case 'reflection':
        return '🪞';
      default:
        return '💭';
    }
  }

  String get formattedTime {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${timestamp.month}/${timestamp.day}';
  }
}
