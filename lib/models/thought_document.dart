class ThoughtDocument {
  final String id;
  String title;
  String topic;
  String category;
  List<String> keywords;
  List<String> thoughtIds;
  DateTime createdAt;
  DateTime updatedAt;
  String? aiSummary;
  int thoughtCount;

  ThoughtDocument({
    required this.id,
    required this.title,
    required this.topic,
    required this.category,
    List<String>? keywords,
    List<String>? thoughtIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.aiSummary,
    this.thoughtCount = 1,
  })  : keywords = keywords ?? [],
        thoughtIds = thoughtIds ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'topic': topic,
      'category': category,
      'keywords': keywords,
      'thoughtIds': thoughtIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'aiSummary': aiSummary,
      'thoughtCount': thoughtCount,
    };
  }

  factory ThoughtDocument.fromMap(Map<dynamic, dynamic> map) {
    return ThoughtDocument(
      id: map['id'] as String,
      title: map['title'] as String,
      topic: map['topic'] as String,
      category: map['category'] as String,
      keywords: (map['keywords'] as List?)?.cast<String>() ?? [],
      thoughtIds: (map['thoughtIds'] as List?)?.cast<String>() ?? [],
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      aiSummary: map['aiSummary'] as String?,
      thoughtCount: map['thoughtCount'] as int? ?? 1,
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

  String get categoryLabel {
    switch (category) {
      case 'work':
        return 'Work';
      case 'life':
        return 'Life';
      case 'idea':
        return 'Ideas';
      case 'learning':
        return 'Learning';
      case 'project':
        return 'Projects';
      case 'reflection':
        return 'Reflections';
      default:
        return 'General';
    }
  }
}
