import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/thought_record.dart';
import '../models/thought_document.dart';
import 'data_store.dart';

class ThoughtProcessor {
  final DataStore _store = DataStore();
  final String? apiKey;
  final String apiEndpoint;
  final String model;
  bool enableSuggestions;

  ThoughtProcessor({
    this.apiKey,
    this.apiEndpoint =
        'https://open.bigmodel.cn/api/paas/v4/chat/completions',
    this.model = 'glm-4-flash',
    this.enableSuggestions = false,
  });

  // ================================================================
  //  NEW STRATEGY:
  //    1. Parse user #tag (highest priority)
  //    2. AI analyzes the thought INDEPENDENTLY (no existing topics given)
  //    3. After analysis, try to match the resulting topic against
  //       existing documents — merge only on exact match
  //    4. Optionally generate action suggestion
  // ================================================================

  /// Main capture pipeline
  Future<ThoughtRecord> capture(String text) async {
    // --- Step 0: Parse #hashtag from the first line ---
    final parsed = _parseHashtag(text);
    final String? userTag = parsed.tag;
    final String cleanText = parsed.body;

    // --- Step 1: Save raw thought immediately ---
    final thought = ThoughtRecord(
      id: const Uuid().v4(),
      text: cleanText.trim(),
      timestamp: DateTime.now(),
      status: 'raw',
    );
    await _store.saveThought(thought);

    // --- Step 2: Analyze INDEPENDENTLY (no existing topics context) ---
    try {
      final analysis = await _analyzeIndependently(cleanText);
      // If user provided a #tag, it overrides the AI topic
      thought.topic = userTag ?? (analysis['topic'] as String?);
      thought.keywords =
          List<String>.from(analysis['keywords'] as List? ?? []);
      thought.category = analysis['category'] as String?;
      thought.emotionalTone = analysis['emotional_tone'] as String?;
      thought.summary = analysis['summary'] as String?;
      thought.status = 'analyzed';
      await _store.saveThought(thought);
    } catch (e) {
      if (kDebugMode) debugPrint('LLM analysis failed: $e');
      _localFallbackAnalysis(thought);
      if (userTag != null) thought.topic = userTag;
      await _store.saveThought(thought);
    }

    // --- Step 3: Post-analysis matching — find existing doc by topic ---
    await _postAnalysisMatch(thought);

    // --- Step 4: Suggestion (optional) ---
    if (enableSuggestions) {
      try {
        final suggestion = await _generateSuggestion(thought);
        if (suggestion != null && suggestion.isNotEmpty) {
          thought.aiSuggestion = suggestion;
          await _store.saveThought(thought);
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Suggestion generation failed: $e');
      }
    }

    return thought;
  }

  // ======================== #Tag Parsing ========================

  /// Parse leading #tag from first line.
  /// Returns (tag, body-without-tag-line).
  /// Supports:  #topic body...   or   #topic\nbody...
  _ParsedInput _parseHashtag(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('#')) return _ParsedInput(null, trimmed);

    // Find the tag: everything from # to first whitespace/newline
    final firstLine = trimmed.split('\n').first.trim();

    // Could be "#topic rest of thought" or just "#topic"
    final match = RegExp(r'^#\s*(\S+(?:\s+\S+){0,3})').firstMatch(firstLine);
    if (match == null) return _ParsedInput(null, trimmed);

    final tag = match.group(1)!.trim();
    // The body is everything after the tag portion on the first line,
    // plus any subsequent lines.
    String body = firstLine.substring(match.end).trim();
    final lines = trimmed.split('\n');
    if (lines.length > 1) {
      final rest = lines.sublist(1).join('\n').trim();
      body = body.isEmpty ? rest : '$body\n$rest';
    }
    // If body is empty, use tag as body too
    if (body.isEmpty) body = tag;

    return _ParsedInput(tag, body);
  }

  // ======================== Independent Analysis ========================

  /// Analyze the thought WITHOUT seeing existing topics.
  /// AI generates its own fresh topic from the content alone.
  Future<Map<String, dynamic>> _analyzeIndependently(String text) async {
    if (apiKey == null || apiKey!.isEmpty) {
      return _localAnalysis(text);
    }

    const systemPrompt = '''You are a thought organizer. Analyze this thought and create a concise topic label for it.

Return JSON only:
{
  "topic": "concise topic label (2-4 words, same language as input)",
  "keywords": ["kw1","kw2","kw3","kw4","kw5"],
  "category": "work|life|idea|learning|project|reflection",
  "emotional_tone": "neutral|excited|concerned|curious|frustrated|hopeful",
  "summary": "one-line summary (same language as input)"
}

Rules:
- The topic should capture the SPECIFIC subject, not a generic label
- Good: "React性能优化", "周末露营计划", "Rust学习路线"
- Bad: "工作想法", "学习笔记", "生活记录" (too generic)
- Keywords should be specific enough for retrieval
- Use the SAME language as the input
- JSON only, no extra text''';

    final response = await http
        .post(
          Uri.parse(apiEndpoint),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'response_format': {'type': 'json_object'},
            'temperature': 0.3,
            'messages': [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': text},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      final content = body['choices'][0]['message']['content'] as String;
      return jsonDecode(content) as Map<String, dynamic>;
    } else {
      throw Exception(
          'Zhipu API Error: ${response.statusCode} ${response.body}');
    }
  }

  // ======================== Post-Analysis Matching ========================

  /// After independent analysis, try to match the thought's topic
  /// against existing documents. Only merge on EXACT topic match.
  Future<void> _postAnalysisMatch(ThoughtRecord thought) async {
    final existingDocs = _store.getAllDocuments();
    final thoughtTopic = (thought.topic ?? '').trim().toLowerCase();
    ThoughtDocument? bestMatch;

    if (thoughtTopic.isNotEmpty) {
      for (final doc in existingDocs) {
        if (doc.topic.trim().toLowerCase() == thoughtTopic) {
          bestMatch = doc;
          break;
        }
      }
    }

    if (bestMatch != null) {
      // Merge into existing document
      bestMatch.thoughtIds.add(thought.id);
      final existingKwSet =
          bestMatch.keywords.map((k) => k.toLowerCase()).toSet();
      for (final kw in thought.keywords) {
        if (!existingKwSet.contains(kw.toLowerCase())) {
          bestMatch.keywords.add(kw);
        }
      }
      bestMatch.thoughtCount++;
      bestMatch.updatedAt = DateTime.now();
      thought.parentDocId = bestMatch.id;
      thought.status = 'merged';
      await _store.saveDocument(bestMatch);
    } else {
      // Create new document
      final newDoc = ThoughtDocument(
        id: const Uuid().v4(),
        title: '${thought.categoryEmoji} ${thought.topic ?? "Untitled"}',
        topic: thought.topic ?? 'Untitled',
        category: thought.category ?? 'idea',
        keywords: List.from(thought.keywords),
        thoughtIds: [thought.id],
        thoughtCount: 1,
      );
      thought.parentDocId = newDoc.id;
      thought.status = 'merged';
      await _store.saveDocument(newDoc);
    }

    // Update keyword index
    for (final keyword in thought.keywords) {
      await _store.updateKeywordIndex(
        keyword.toLowerCase(),
        thought.id,
        thought.parentDocId!,
      );
    }

    await _store.saveThought(thought);
  }

  // ======================== Local Fallback ========================

  Map<String, dynamic> _localAnalysis(String text) {
    final lower = text.toLowerCase();
    String category = 'idea';
    if (_containsAny(lower, [
      'work', 'meeting', 'deadline', 'project', 'task', 'boss', 'client',
      'office', 'team', 'sprint', 'review', 'standup',
      '\u5de5\u4f5c', '\u4f1a\u8bae', '\u9879\u76ee', '\u4efb\u52a1',
      '\u9700\u6c42', '\u4e0a\u7ebf', '\u6392\u671f', '\u56e2\u961f',
      '\u540c\u4e8b', '\u8001\u677f',
    ])) {
      category = 'work';
    } else if (_containsAny(lower, [
      'learn', 'read', 'study', 'course', 'book', 'tutorial', 'lecture',
      '\u5b66\u4e60', '\u8bfb\u4e66', '\u8bfe\u7a0b', '\u6559\u7a0b',
      '\u8bba\u6587', '\u77e5\u8bc6', '\u7814\u7a76',
    ])) {
      category = 'learning';
    } else if (_containsAny(lower, [
      'feel', 'think', 'wonder', 'maybe', 'reflect',
      '\u89c9\u5f97', '\u611f\u89c9', '\u6216\u8bb8', '\u53cd\u601d',
      '\u56de\u987e', '\u601d\u8003',
    ])) {
      category = 'reflection';
    } else if (_containsAny(lower, [
      'build', 'create', 'launch', 'develop', 'design', 'prototype',
      '\u5f00\u53d1', '\u6784\u5efa', '\u8bbe\u8ba1', '\u505a\u4e00\u4e2a',
      '\u642d\u5efa', '\u4ea7\u54c1',
    ])) {
      category = 'project';
    } else if (_containsAny(lower, [
      'home', 'family', 'health', 'cook', 'exercise', 'sleep',
      '\u5bb6', '\u5065\u5eb7', '\u751f\u6d3b', '\u953b\u70bc',
      '\u996e\u98df', '\u4f11\u606f',
    ])) {
      category = 'life';
    }

    final words = <String>[];
    final cjkMatches =
        RegExp(r'[\u4e00-\u9fff]{2,}').allMatches(text);
    for (final m in cjkMatches) {
      words.add(m.group(0)!);
    }
    const stopwords = {
      'the', 'and', 'for', 'that', 'this', 'with', 'from', 'have', 'has',
      'but', 'not', 'are', 'was', 'were', 'been', 'will', 'would', 'could',
      'should', 'can', 'may', 'might', 'shall', 'about', 'into', 'also',
    };
    final latinMatches =
        RegExp(r'[a-zA-Z]{3,}').allMatches(text.toLowerCase());
    for (final m in latinMatches) {
      final w = m.group(0)!;
      if (!stopwords.contains(w)) words.add(w);
    }

    final uniqueWords = words.toSet().take(5).toList();
    final topic = uniqueWords.take(2).join(' ');

    return {
      'topic': topic.isEmpty ? 'Quick Thought' : topic,
      'keywords': uniqueWords.isEmpty ? ['thought'] : uniqueWords,
      'category': category,
      'emotional_tone': 'neutral',
      'summary': text.length > 80 ? '${text.substring(0, 77)}...' : text,
    };
  }

  void _localFallbackAnalysis(ThoughtRecord thought) {
    final analysis = _localAnalysis(thought.text);
    thought.topic = analysis['topic'] as String?;
    thought.keywords = List<String>.from(analysis['keywords'] as List);
    thought.category = analysis['category'] as String?;
    thought.emotionalTone = analysis['emotional_tone'] as String?;
    thought.summary = analysis['summary'] as String?;
    thought.status = 'analyzed';
  }

  // ======================== Action Suggestion ========================

  Future<String?> _generateSuggestion(ThoughtRecord thought) async {
    if (apiKey == null || apiKey!.isEmpty) {
      return _localSuggestion(thought);
    }

    const systemPrompt =
        '''You are a concise action advisor. The user just recorded a fleeting thought.
Your job: turn their vague idea into a clear, actionable next step.

Rules:
- Maximum 2 short sentences
- Be specific and actionable (what to do, not what to think)
- Match the language of the input (Chinese input -> Chinese reply)
- Tone: warm, encouraging, like a helpful friend
- If it's an emotion/reflection, give a gentle coping suggestion
- If it's a task/idea, give the smallest concrete first step
- Never repeat the original thought
- Never use bullet points or numbering
- Keep it light — reduce mental burden, don't add to it''';

    final userMsg = thought.text;
    final ctx = thought.topic != null
        ? 'Topic: ${thought.topic}, Category: ${thought.category}\n\nThought: $userMsg'
        : userMsg;

    try {
      final response = await http
          .post(
            Uri.parse(apiEndpoint),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'temperature': 0.7,
              'max_tokens': 100,
              'messages': [
                {'role': 'system', 'content': systemPrompt},
                {'role': 'user', 'content': ctx},
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final content =
            body['choices'][0]['message']['content'] as String;
        return content.trim();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Suggestion API error: $e');
    }

    return _localSuggestion(thought);
  }

  String _localSuggestion(ThoughtRecord thought) {
    final cat = thought.category ?? 'idea';
    final hasCJK = RegExp(r'[\u4e00-\u9fff]').hasMatch(thought.text);

    if (hasCJK) {
      switch (cat) {
        case 'work':
          return '\u628a\u8fd9\u4ef6\u4e8b\u62c6\u6210\u4e00\u4e2a\u5c0f\u4efb\u52a1\uff0c\u5148\u82b1\u4e94\u5206\u949f\u5b8c\u6210\u7b2c\u4e00\u6b65\u3002';
        case 'learning':
          return '\u627e\u4e00\u7bc7\u76f8\u5173\u7684\u77ed\u6587\u6216\u89c6\u9891\uff0c\u82b1\u5341\u5206\u949f\u5feb\u901f\u4e86\u89e3\u6838\u5fc3\u6982\u5ff5\u3002';
        case 'reflection':
          return '\u5148\u6df1\u547c\u5438\u4e09\u6b21\uff0c\u7136\u540e\u7528\u4e00\u53e5\u8bdd\u5199\u4e0b\u73b0\u5728\u6700\u60f3\u6539\u53d8\u7684\u4e00\u4ef6\u4e8b\u3002';
        case 'project':
          return '\u5148\u5199\u4e0b\u8fd9\u4e2a\u9879\u76ee\u7684\u4e00\u53e5\u8bdd\u76ee\u6807\uff0c\u7136\u540e\u5217\u51fa\u4eca\u5929\u80fd\u505a\u7684\u6700\u5c0f\u884c\u52a8\u3002';
        case 'life':
          return '\u73b0\u5728\u5c31\u8bbe\u4e2a\u63d0\u9192\uff0c\u6bd4\u4f60\u8ba1\u5212\u7684\u65f6\u95f4\u63d0\u524d\u5341\u5206\u949f\u5f00\u59cb\u884c\u52a8\u3002';
        default:
          return '\u628a\u8fd9\u4e2a\u60f3\u6cd5\u8bb0\u4f4f\u4e86\uff0c\u4e0b\u4e00\u6b65\u8bd5\u8bd5\u7528\u4e00\u53e5\u8bdd\u544a\u8bc9\u522b\u4eba\u8fd9\u4e2a\u7075\u611f\u3002';
      }
    } else {
      switch (cat) {
        case 'work':
          return 'Break this into one small task and spend 5 minutes on the first step right now.';
        case 'learning':
          return 'Find a short article or video on this \u2014 10 minutes to grasp the core concept.';
        case 'reflection':
          return 'Take three deep breaths, then write down the one thing you most want to change.';
        case 'project':
          return 'Write a one-sentence goal for this project, then list the smallest action you can take today.';
        case 'life':
          return 'Set a reminder now \u2014 start 10 minutes earlier than you planned.';
        default:
          return 'Try explaining this idea to someone in one sentence \u2014 that\'s your next step.';
      }
    }
  }

  // ======================== Helpers ========================

  bool _containsAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }
}

/// Internal helper for parsing #tag from input
class _ParsedInput {
  final String? tag;
  final String body;
  const _ParsedInput(this.tag, this.body);
}
