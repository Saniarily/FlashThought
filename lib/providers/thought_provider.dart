import 'package:flutter/foundation.dart';
import '../models/thought_record.dart';
import '../models/thought_document.dart';
import '../services/data_store.dart';
import '../services/thought_processor.dart';

class ThoughtProvider extends ChangeNotifier {
  final DataStore _store = DataStore();
  late ThoughtProcessor _processor;

  List<ThoughtRecord> _thoughts = [];
  List<ThoughtDocument> _documents = [];
  bool _isCapturing = false;
  bool _isProcessing = false;
  String? _lastCaptureStatus;
  String _apiKey = '';
  bool _suggestionsEnabled = false;

  List<ThoughtRecord> get thoughts => _thoughts;
  List<ThoughtDocument> get documents => _documents;
  bool get isCapturing => _isCapturing;
  bool get isProcessing => _isProcessing;
  String? get lastCaptureStatus => _lastCaptureStatus;
  String get apiKey => _apiKey;
  bool get suggestionsEnabled => _suggestionsEnabled;

  int get totalThoughts => _thoughts.length;
  int get totalDocuments => _documents.length;
  int get completedCount => _thoughts.where((t) => t.isCompleted).length;

  Map<String, int> get categoryStats {
    final stats = <String, int>{};
    for (final doc in _documents) {
      stats[doc.category] = (stats[doc.category] ?? 0) + doc.thoughtCount;
    }
    return stats;
  }

  /// Get thoughts grouped by date (for heatmap)
  Map<DateTime, int> get dailyThoughtCounts {
    final counts = <DateTime, int>{};
    for (final t in _thoughts) {
      final day = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  /// Get completed thoughts sorted by completedAt (newest first)
  List<ThoughtRecord> get completedThoughts {
    return _thoughts.where((t) => t.isCompleted).toList()
      ..sort((a, b) => (b.completedAt ?? b.timestamp)
          .compareTo(a.completedAt ?? a.timestamp));
  }

  ThoughtProvider() {
    _processor = ThoughtProcessor();
  }

  Future<void> init() async {
    _apiKey = _store.getSetting('api_key') ?? '';
    _suggestionsEnabled =
        (_store.getSetting('suggestions_enabled') ?? 'false') == 'true';
    _processor = ThoughtProcessor(
      apiKey: _apiKey,
      enableSuggestions: _suggestionsEnabled,
    );
    _refreshData();
  }

  void updateApiKey(String key) {
    _apiKey = key;
    _store.saveSetting('api_key', key);
    _processor = ThoughtProcessor(
      apiKey: key,
      enableSuggestions: _suggestionsEnabled,
    );
    notifyListeners();
  }

  void setSuggestionsEnabled(bool value) {
    _suggestionsEnabled = value;
    _store.saveSetting('suggestions_enabled', value.toString());
    _processor.enableSuggestions = value;
    notifyListeners();
  }

  void setCapturing(bool value) {
    _isCapturing = value;
    notifyListeners();
  }

  /// Quick capture a thought
  Future<ThoughtRecord?> captureThought(String text) async {
    if (text.trim().isEmpty) return null;

    _isProcessing = true;
    _lastCaptureStatus = null;
    notifyListeners();

    try {
      final thought = await _processor.capture(text);

      final isMerged = thought.status == 'merged' && thought.parentDocId != null;
      final topic = thought.topic ?? '\u968F\u8BB0';

      if (isMerged) {
        final doc = _store.getDocument(thought.parentDocId!);
        if (doc != null && doc.thoughtCount > 1) {
          _lastCaptureStatus = '${thought.categoryEmoji} \u5DF2\u5F52\u5165\u300C$topic\u300D';
        } else {
          _lastCaptureStatus = '${thought.categoryEmoji} \u65B0\u4E3B\u9898\uFF1A$topic';
        }
      } else {
        _lastCaptureStatus = '${thought.categoryEmoji} $topic';
      }

      _refreshData();
      _isProcessing = false;
      notifyListeners();
      return thought;
    } catch (e) {
      _lastCaptureStatus = '\u5DF2\u4FDD\u5B58\u5230\u672C\u5730\uFF08AI\u5F85\u5904\u7406\uFF09';
      _isProcessing = false;
      _refreshData();
      notifyListeners();
      if (kDebugMode) debugPrint('Capture error: $e');
      return null;
    }
  }

  // ====== Task Management ======

  /// Mark a thought as completed (triggers confetti in UI)
  Future<void> completeThought(String id) async {
    final thought = _store.getThought(id);
    if (thought == null) return;
    thought.isCompleted = true;
    thought.completedAt = DateTime.now();
    await _store.saveThought(thought);
    _refreshData();
  }

  /// Undo completion
  Future<void> uncompleteThought(String id) async {
    final thought = _store.getThought(id);
    if (thought == null) return;
    thought.isCompleted = false;
    thought.completedAt = null;
    await _store.saveThought(thought);
    _refreshData();
  }

  /// Edit thought text
  Future<void> editThoughtText(String id, String newText) async {
    final thought = _store.getThought(id);
    if (thought == null) return;
    thought.text = newText;
    await _store.saveThought(thought);
    _refreshData();
  }

  /// Set deadline for a thought
  Future<void> setDeadline(String id, DateTime? deadline) async {
    final thought = _store.getThought(id);
    if (thought == null) return;
    thought.deadline = deadline;
    await _store.saveThought(thought);
    _refreshData();
  }

  /// Reorder thoughts within a document
  Future<void> reorderThoughts(String docId, List<String> orderedIds) async {
    for (int i = 0; i < orderedIds.length; i++) {
      final thought = _store.getThought(orderedIds[i]);
      if (thought != null) {
        thought.sortOrder = i;
        await _store.saveThought(thought);
      }
    }
    // Also update the document's thoughtIds order
    final doc = _store.getDocument(docId);
    if (doc != null) {
      doc.thoughtIds = orderedIds;
      await _store.saveDocument(doc);
    }
    _refreshData();
  }

  // ====== Existing methods ======

  List<ThoughtRecord> getThoughtsForDocument(String docId) {
    final thoughts = _store.getThoughtsForDocument(docId);
    // Sort: urgent DDL first, then by sortOrder, then by timestamp
    thoughts.sort((a, b) {
      // Completed items go to the bottom
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      // Urgent items (DDL within 2 days) go to top
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      // Then by sort order
      if (a.sortOrder != b.sortOrder) return a.sortOrder.compareTo(b.sortOrder);
      // Then by timestamp (newest first)
      return b.timestamp.compareTo(a.timestamp);
    });
    return thoughts;
  }

  List<ThoughtRecord> searchThoughts(String query) {
    if (query.trim().isEmpty) return _thoughts;
    final lower = query.toLowerCase();
    return _thoughts.where((t) {
      return t.text.toLowerCase().contains(lower) ||
          (t.topic?.toLowerCase().contains(lower) ?? false) ||
          t.keywords.any((k) => k.toLowerCase().contains(lower));
    }).toList();
  }

  List<ThoughtDocument> searchDocuments(String query) {
    if (query.trim().isEmpty) return _documents;
    final lower = query.toLowerCase();
    return _documents.where((d) {
      return d.topic.toLowerCase().contains(lower) ||
          d.title.toLowerCase().contains(lower) ||
          d.keywords.any((k) => k.toLowerCase().contains(lower));
    }).toList();
  }

  List<ThoughtDocument> getDocumentsByCategory(String category) {
    return _store.getDocumentsByCategory(category);
  }

  Future<void> deleteThought(String id) async {
    await _store.deleteThought(id);
    _refreshData();
  }

  Future<void> deleteDocument(String id) async {
    await _store.deleteDocument(id);
    _refreshData();
  }

  Future<bool> moveThoughtToDoc({
    required String thoughtId,
    required String fromDocId,
    required String toDocId,
  }) async {
    final result = await _store.moveThought(
      thoughtId: thoughtId,
      fromDocId: fromDocId,
      toDocId: toDocId,
    );
    _refreshData();
    return result != null;
  }

  Future<ThoughtDocument?> moveThoughtToNewDoc({
    required String thoughtId,
    required String fromDocId,
  }) async {
    final newDoc = await _store.splitThoughtToNewDoc(
      thoughtId: thoughtId,
      fromDocId: fromDocId,
    );
    _refreshData();
    return newDoc;
  }

  void _refreshData() {
    _thoughts = _store.getAllThoughts();
    _documents = _store.getAllDocuments();
    notifyListeners();
  }
}
