import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/thought_provider.dart';
import '../models/thought_document.dart';
import '../models/thought_record.dart';
import '../widgets/move_thought_sheet.dart';
import '../theme.dart';

class DocumentDetailScreen extends StatefulWidget {
  final ThoughtDocument document;

  const DocumentDetailScreen({super.key, required this.document});

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  bool _isDeleted = false;

  @override
  Widget build(BuildContext context) {
    // If we triggered a delete, show a placeholder — don't pop again
    if (_isDeleted) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: SizedBox.shrink(),
      );
    }

    final provider = context.watch<ThoughtProvider>();
    // Re-fetch document in case it was updated (thoughts moved in/out)
    final freshDoc = provider.documents
        .where((d) => d.id == widget.document.id)
        .toList();

    // If this document was deleted externally (e.g. all thoughts moved out), pop back
    if (freshDoc.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isDeleted) {
          _isDeleted = true;
          Navigator.of(context).pop();
        }
      });
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final document = freshDoc.first;
    final thoughts = provider.getThoughtsForDocument(document.id);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(document.topic),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: AppColors.textTertiary),
            onPressed: () => _confirmDelete(context, document),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Topic header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _categoryColor(document.category),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          document.topic,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${document.categoryLabel}  ·  ${document.thoughtCount} thoughts  ·  Updated ${_formatDate(document.updatedAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  if (document.aiSummary != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.sageSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.auto_awesome_rounded,
                                size: 14, color: AppColors.sage),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              document.aiSummary!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.sage,
                                fontStyle: FontStyle.italic,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Keywords
            if (document.keywords.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'KEYWORDS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: document.keywords.map((k) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: AppColors.borderLight, width: 0.5),
                    ),
                    child: Text(
                      k,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Thoughts list
            const SizedBox(height: 24),
            Row(
              children: [
                const Text(
                  'THOUGHTS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                // Hint for long-press
                if (thoughts.length > 1)
                  Text(
                    'long-press to move',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textTertiary.withValues(alpha: 0.6),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            if (thoughts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'No thoughts linked',
                    style: TextStyle(
                        color: AppColors.textTertiary, fontSize: 13),
                  ),
                ),
              ),

            ...thoughts.asMap().entries.map((entry) {
              final i = entry.key;
              final t = entry.value;
              final isLast = i == thoughts.length - 1;
              return _buildThoughtNode(context, t, isLast, document);
            }),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildThoughtNode(
    BuildContext context,
    ThoughtRecord thought,
    bool isLast,
    ThoughtDocument document,
  ) {
    final time = DateFormat('MMM d, HH:mm').format(thought.timestamp);

    return GestureDetector(
      onLongPress: () async {
        final moved = await MoveThoughtSheet.show(context, thought);
        // If a move happened, the provider will notify and UI updates
        if (moved == true && mounted) {
          // setState not needed — provider notifies automatically
        }
      },
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline track
            SizedBox(
              width: 20,
              child: Column(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.amberSoft, width: 2),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 1,
                        color: AppColors.borderLight,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Content
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            time,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textTertiary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        // Move icon
                        GestureDetector(
                          onTap: () =>
                              MoveThoughtSheet.show(context, thought),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.swap_horiz_rounded,
                              size: 15,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      thought.text,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                    // AI Suggestion (Action Nudge)
                    if (thought.aiSuggestion != null &&
                        thought.aiSuggestion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.2),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.lightbulb_rounded,
                                  size: 12,
                                  color: AppColors.amber,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  thought.aiSuggestion!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.amber,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ThoughtDocument document) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete this topic?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        content: Text(
          '${document.thoughtCount} thought(s) will be unlinked but preserved.',
          style: const TextStyle(
              fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              // Mark as deleted to prevent rebuild from double-popping
              _isDeleted = true;
              // Close dialog first
              Navigator.pop(ctx);
              // Pop this detail page back to Topics list
              Navigator.pop(context);
              // Then delete — provider notifies, KnowledgeBaseScreen rebuilds
              context
                  .read<ThoughtProvider>()
                  .deleteDocument(document.id);
            },
            child: const Text('Delete',
                style: TextStyle(color: Color(0xFFCF6679))),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(date);
  }

  Color _categoryColor(String cat) {
    switch (cat) {
      case 'work':
        return AppColors.sage;
      case 'idea':
        return AppColors.amber;
      case 'learning':
        return const Color(0xFF8FAABE);
      case 'project':
        return const Color(0xFFB08EAD);
      case 'life':
        return const Color(0xFFA3C9A8);
      case 'reflection':
        return const Color(0xFFCBB89D);
      default:
        return AppColors.textTertiary;
    }
  }
}
