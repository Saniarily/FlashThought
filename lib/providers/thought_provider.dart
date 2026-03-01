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
  Map<String, int> get categoryStats {
    final stats = <String, int>{};
    for (final doc in _documents) {
      stats[doc.category] = (stats[doc.category] ?? 0) + doc.thoughtCount;
    }
    return stats;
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

      // Build user-friendly status message
      final isMerged = thought.status == 'merged' && thought.parentDocId != null;
      final topic = thought.topic ?? 'Quick Thought';

      if (isMerged) {
        // Check if merged into existing doc (count > 1) or new doc
        final doc = _store.getDocument(thought.parentDocId!);
        if (doc != null && doc.thoughtCount > 1) {
          _lastCaptureStatus = '${thought.categoryEmoji} Merged into "$topic"';
        } else {
          _lastCaptureStatus = '${thought.categoryEmoji} New topic: $topic';
        }
      } else {
        _lastCaptureStatus = '${thought.categoryEmoji} $topic';
      }

      _refreshData();
      _isProcessing = false;
      notifyListeners();
      return thought;
    } catch (e) {
      _lastCaptureStatus = 'Saved locally (AI pending)';
      _isProcessing = false;
      _refreshData();
      notifyListeners();
      if (kDebugMode) debugPrint('Capture error: $e');
      return null;
    }
  }

  List<ThoughtRecord> getThoughtsForDocument(String docId) {
    return _store.getThoughtsForDocument(docId);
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

  /// Move a thought to an existing topic document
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

  /// Split a thought out into its own new topic document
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
