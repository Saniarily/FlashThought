import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/thought_record.dart';
import '../models/thought_document.dart';

class DataStore {
  static final DataStore _instance = DataStore._internal();
  factory DataStore() => _instance;
  DataStore._internal();

  late Box<Map> _thoughtsBox;
  late Box<Map> _documentsBox;
  late Box<Map> _keywordIndexBox;
  late Box<String> _settingsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _thoughtsBox = await Hive.openBox<Map>('thoughts');
    _documentsBox = await Hive.openBox<Map>('documents');
    _keywordIndexBox = await Hive.openBox<Map>('keyword_index');
    _settingsBox = await Hive.openBox<String>('settings');
  }

  // ====== Thoughts CRUD ======
  Future<void> saveThought(ThoughtRecord thought) async {
    await _thoughtsBox.put(thought.id, thought.toMap());
  }

  ThoughtRecord? getThought(String id) {
    final map = _thoughtsBox.get(id);
    if (map == null) return null;
    return ThoughtRecord.fromMap(map);
  }

  List<ThoughtRecord> getAllThoughts() {
    return _thoughtsBox.values
        .map((m) => ThoughtRecord.fromMap(m))
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  List<ThoughtRecord> getThoughtsByStatus(String status) {
    return getAllThoughts().where((t) => t.status == status).toList();
  }

  Future<void> deleteThought(String id) async {
    // First, unlink from parent document
    final thought = getThought(id);
    if (thought != null && thought.parentDocId != null) {
      final doc = getDocument(thought.parentDocId!);
      if (doc != null) {
        doc.thoughtIds.remove(id);
        doc.thoughtCount = doc.thoughtIds.length;
        if (doc.thoughtIds.isEmpty) {
          // Document has no thoughts left — remove it and clean keywords
          await _cleanKeywordIndex(docId: doc.id, thoughtId: id);
          await _documentsBox.delete(doc.id);
        } else {
          doc.updatedAt = DateTime.now();
          await saveDocument(doc);
          // Clean this thought's entries from keyword index
          await _cleanKeywordIndex(thoughtId: id);
        }
      }
    }
    await _thoughtsBox.delete(id);
  }

  // ====== Documents CRUD ======
  Future<void> saveDocument(ThoughtDocument doc) async {
    await _documentsBox.put(doc.id, doc.toMap());
  }

  ThoughtDocument? getDocument(String id) {
    final map = _documentsBox.get(id);
    if (map == null) return null;
    return ThoughtDocument.fromMap(map);
  }

  List<ThoughtDocument> getAllDocuments() {
    return _documentsBox.values
        .map((m) => ThoughtDocument.fromMap(m))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  List<ThoughtDocument> getDocumentsByCategory(String category) {
    return getAllDocuments().where((d) => d.category == category).toList();
  }

  List<ThoughtRecord> getThoughtsForDocument(String docId) {
    return getAllThoughts().where((t) => t.parentDocId == docId).toList();
  }

  Future<void> deleteDocument(String id) async {
    // Clean keyword index for this document
    await _cleanKeywordIndex(docId: id);
    // Also unlink thoughts
    final thoughts = getThoughtsForDocument(id);
    for (final t in thoughts) {
      t.parentDocId = null;
      t.status = 'analyzed';
      await saveThought(t);
    }
    await _documentsBox.delete(id);
  }

  // ====== Move Thought Between Documents ======
  /// Move a thought from one document to another (or to a brand-new document).
  /// Returns the target document after the move.
  Future<ThoughtDocument?> moveThought({
    required String thoughtId,
    required String fromDocId,
    required String toDocId,
  }) async {
    final thought = getThought(thoughtId);
    if (thought == null) return null;

    // --- Remove from source doc ---
    final fromDoc = getDocument(fromDocId);
    if (fromDoc != null) {
      fromDoc.thoughtIds.remove(thoughtId);
      fromDoc.thoughtCount = fromDoc.thoughtIds.length;
      if (fromDoc.thoughtIds.isEmpty) {
        // Source doc is empty — delete it
        await _documentsBox.delete(fromDocId);
      } else {
        fromDoc.updatedAt = DateTime.now();
        await saveDocument(fromDoc);
      }
    }

    // --- Add to target doc ---
    final toDoc = getDocument(toDocId);
    if (toDoc == null) return null;

    if (!toDoc.thoughtIds.contains(thoughtId)) {
      toDoc.thoughtIds.add(thoughtId);
    }
    toDoc.thoughtCount = toDoc.thoughtIds.length;
    // Merge keywords
    final existingKwSet = toDoc.keywords.map((k) => k.toLowerCase()).toSet();
    for (final kw in thought.keywords) {
      if (!existingKwSet.contains(kw.toLowerCase())) {
        toDoc.keywords.add(kw);
      }
    }
    toDoc.updatedAt = DateTime.now();
    await saveDocument(toDoc);

    // --- Update thought pointer ---
    thought.parentDocId = toDocId;
    thought.status = 'merged';
    await saveThought(thought);

    return toDoc;
  }

  /// Create a new document from a single thought (split out).
  Future<ThoughtDocument> splitThoughtToNewDoc({
    required String thoughtId,
    required String fromDocId,
  }) async {
    final thought = getThought(thoughtId);

    // Remove from source doc
    final fromDoc = getDocument(fromDocId);
    if (fromDoc != null) {
      fromDoc.thoughtIds.remove(thoughtId);
      fromDoc.thoughtCount = fromDoc.thoughtIds.length;
      if (fromDoc.thoughtIds.isEmpty) {
        await _documentsBox.delete(fromDocId);
      } else {
        fromDoc.updatedAt = DateTime.now();
        await saveDocument(fromDoc);
      }
    }

    // Create new doc
    final newDoc = ThoughtDocument(
      id: const Uuid().v4(),
      title: thought != null
          ? '${thought.categoryEmoji} ${thought.topic ?? "Untitled"}'
          : 'Untitled',
      topic: thought?.topic ?? 'Untitled',
      category: thought?.category ?? 'idea',
      keywords: thought != null ? List.from(thought.keywords) : [],
      thoughtIds: [thoughtId],
      thoughtCount: 1,
    );
    await saveDocument(newDoc);

    // Update thought
    if (thought != null) {
      thought.parentDocId = newDoc.id;
      thought.status = 'merged';
      await saveThought(thought);
    }

    return newDoc;
  }

  // ====== Keyword Index ======
  /// Remove a thought and/or document from keyword index entries.
  /// If both IDs are removed from an entry, delete the entry entirely.
  Future<void> _cleanKeywordIndex({String? thoughtId, String? docId}) async {
    final keysToDelete = <String>[];
    for (final key in _keywordIndexBox.keys) {
      final entry = _keywordIndexBox.get(key);
      if (entry == null) continue;
      final map = Map<String, dynamic>.from(entry);
      final tIds = List<String>.from(map['thoughtIds'] ?? []);
      final dIds = List<String>.from(map['docIds'] ?? []);
      bool changed = false;
      if (thoughtId != null && tIds.remove(thoughtId)) changed = true;
      if (docId != null && dIds.remove(docId)) changed = true;
      if (changed) {
        if (tIds.isEmpty && dIds.isEmpty) {
          keysToDelete.add(key as String);
        } else {
          map['thoughtIds'] = tIds;
          map['docIds'] = dIds;
          await _keywordIndexBox.put(key, map);
        }
      }
    }
    for (final k in keysToDelete) {
      await _keywordIndexBox.delete(k);
    }
  }

  Future<void> updateKeywordIndex(
      String keyword, String thoughtId, String docId) async {
    final existing = _keywordIndexBox.get(keyword);
    final Map<String, dynamic> indexEntry = existing != null
        ? Map<String, dynamic>.from(existing)
        : {'thoughtIds': <String>[], 'docIds': <String>[]};

    final thoughtIds = List<String>.from(indexEntry['thoughtIds'] ?? []);
    final docIds = List<String>.from(indexEntry['docIds'] ?? []);

    if (!thoughtIds.contains(thoughtId)) thoughtIds.add(thoughtId);
    if (!docIds.contains(docId)) docIds.add(docId);

    indexEntry['thoughtIds'] = thoughtIds;
    indexEntry['docIds'] = docIds;

    await _keywordIndexBox.put(keyword, indexEntry);
  }

  List<String> searchByKeyword(String query) {
    final results = <String>{};
    final queryLower = query.toLowerCase();
    for (final key in _keywordIndexBox.keys) {
      if ((key as String).toLowerCase().contains(queryLower)) {
        final entry = _keywordIndexBox.get(key);
        if (entry != null) {
          final ids = List<String>.from(entry['thoughtIds'] ?? []);
          results.addAll(ids);
        }
      }
    }
    return results.toList();
  }

  // ====== Settings ======
  Future<void> saveSetting(String key, String value) async {
    await _settingsBox.put(key, value);
  }

  String? getSetting(String key) {
    return _settingsBox.get(key);
  }

  // ====== Stats ======
  int get totalThoughts => _thoughtsBox.length;
  int get totalDocuments => _documentsBox.length;
  int get pendingAnalysis =>
      getThoughtsByStatus('raw').length +
      getThoughtsByStatus('analyzed').length;

  Map<String, int> getCategoryStats() {
    final stats = <String, int>{};
    for (final doc in getAllDocuments()) {
      stats[doc.category] = (stats[doc.category] ?? 0) + doc.thoughtCount;
    }
    return stats;
  }
}
