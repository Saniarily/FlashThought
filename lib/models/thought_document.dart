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
}
