import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/thought_provider.dart';
import '../models/thought_document.dart';
import '../models/thought_record.dart';
import '../widgets/move_thought_sheet.dart';
import '../widgets/confetti_overlay.dart';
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
    if (_isDeleted) {
      return const Scaffold(backgroundColor: AppColors.bg, body: SizedBox.shrink());
    }

    final provider = context.watch<ThoughtProvider>();
    final freshDoc = provider.documents.where((d) => d.id == widget.document.id).toList();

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
            icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textTertiary),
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
                        width: 4, height: 24,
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
                            fontSize: 20, fontWeight: FontWeight.w400,
                            color: AppColors.textPrimary, letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${document.categoryLabel}  \u00B7  ${document.thoughtCount} \u6761\u8BB0\u5F55  \u00B7  \u66F4\u65B0\u4E8E ${_formatDate(document.updatedAt)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
                  ),
                  if (document.aiSummary != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.sageSoft, borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.sage),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SelectableText(
                              document.aiSummary!,
                              style: const TextStyle(
                                fontSize: 13, color: AppColors.sage,
                                fontStyle: FontStyle.italic, height: 1.5,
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
                '\u5173\u952E\u8BCD',
                style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary, letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6, runSpacing: 6,
                children: document.keywords.map((k) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.borderLight, width: 0.5),
                    ),
                    child: Text(k, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  );
                }).toList(),
              ),
            ],

            // Thoughts list
            const SizedBox(height: 24),
            Row(
              children: [
                const Text(
                  '\u8BB0\u5F55',
                  style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary, letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                if (thoughts.length > 1)
                  Text(
                    '\u957F\u6309\u79FB\u52A8  \u00B7  \u62D6\u62FD\u6392\u5E8F',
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
                  child: Text('\u6682\u65E0\u5173\u8054\u8BB0\u5F55',
                      style: TextStyle(color: AppColors.textTertiary, fontSize: 13)),
                ),
              ),

            // Reorderable list
            if (thoughts.isNotEmpty)
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: thoughts.length,
                onReorder: (oldIndex, newIndex) {
                  if (newIndex > oldIndex) newIndex--;
                  final ids = thoughts.map((t) => t.id).toList();
                  final id = ids.removeAt(oldIndex);
                  ids.insert(newIndex, id);
                  context.read<ThoughtProvider>().reorderThoughts(document.id, ids);
                },
                itemBuilder: (context, i) {
                  final t = thoughts[i];
                  final isLast = i == thoughts.length - 1;
                  return ReorderableDragStartListener(
                    key: Key(t.id),
                    index: i,
                    child: _buildThoughtNode(context, t, isLast, document),
                  );
                },
              ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildThoughtNode(
    BuildContext context, ThoughtRecord thought, bool isLast, ThoughtDocument document,
  ) {
    final time = DateFormat('M\u6708d\u65E5 HH:mm').format(thought.timestamp);
    final isCompleted = thought.isCompleted;

    return GestureDetector(
      onLongPress: () async {
        await MoveThoughtSheet.show(context, thought);
      },
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline track + complete button
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => _toggleComplete(context, thought),
                    child: Container(
                      width: 18, height: 18,
                      margin: const EdgeInsets.only(top: 3),
                      child: isCompleted
                          ? const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.sage)
                          : Icon(Icons.radio_button_unchecked_rounded, size: 18,
                              color: thought.isUrgent
                                  ? const Color(0xFFCF6679)
                                  : AppColors.amber.withValues(alpha: 0.5)),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 1, color: AppColors.borderLight),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(time,
                            style: const TextStyle(
                              fontSize: 11, color: AppColors.textTertiary,
                            )),
                        ),
                        // DDL button
                        GestureDetector(
                          onTap: () => _setDeadline(context, thought),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.schedule_rounded, size: 14,
                              color: thought.deadline != null
                                  ? AppColors.amber
                                  : AppColors.textTertiary.withValues(alpha: 0.4)),
                          ),
                        ),
                        // Edit button
                        GestureDetector(
                          onTap: () => _editThought(context, thought),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.edit_outlined, size: 14,
                                color: AppColors.textTertiary.withValues(alpha: 0.4)),
                          ),
                        ),
                        // Move icon
                        GestureDetector(
                          onTap: () => MoveThoughtSheet.show(context, thought),
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.swap_horiz_rounded, size: 15, color: AppColors.textTertiary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Thought text (selectable)
                    SelectableText(
                      thought.text,
                      style: TextStyle(
                        fontSize: 14, height: 1.6,
                        color: isCompleted ? AppColors.textTertiary : AppColors.textPrimary,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textTertiary,
                      ),
                    ),

                    // DDL badge
                    if (thought.deadline != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _buildDeadlineBadge(thought),
                      ),

                    // AI Suggestion (selectable)
                    if (thought.aiSuggestion != null && thought.aiSuggestion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.2), width: 0.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(Icons.lightbulb_rounded, size: 12, color: AppColors.amber),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: SelectableText(
                                  thought.aiSuggestion!,
                                  style: const TextStyle(
                                    fontSize: 12, color: AppColors.amber, height: 1.4,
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

  Widget _buildDeadlineBadge(ThoughtRecord thought) {
    final isOverdue = thought.isOverdue;
    final isUrgent = thought.isUrgent;
    final ddl = thought.deadline!;
    final label = '${ddl.month}/${ddl.day} ${DateFormat('HH:mm').format(ddl)}';

    Color bgColor, textColor;
    if (thought.isCompleted) {
      bgColor = AppColors.surfaceAlt;
      textColor = AppColors.textTertiary;
    } else if (isOverdue) {
      bgColor = const Color(0xFFFDE8E8);
      textColor = const Color(0xFFCF6679);
    } else if (isUrgent) {
      bgColor = const Color(0xFFFFF3E0);
      textColor = const Color(0xFFE65100);
    } else {
      bgColor = AppColors.surfaceAlt;
      textColor = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(4)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: 11, color: textColor),
          const SizedBox(width: 4),
          Text(
            isOverdue ? '\u5DF2\u8FC7\u671F $label' : '\u622A\u6B62 $label',
            style: TextStyle(fontSize: 11, color: textColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  void _toggleComplete(BuildContext context, ThoughtRecord thought) {
    final provider = context.read<ThoughtProvider>();
    if (thought.isCompleted) {
      provider.uncompleteThought(thought.id);
    } else {
      provider.completeThought(thought.id);
      ConfettiOverlay.show(context);
    }
  }

  Future<void> _setDeadline(BuildContext context, ThoughtRecord thought) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: thought.deadline ?? now.add(const Duration(days: 1)),
      firstDate: now, lastDate: now.add(const Duration(days: 365)),
      helpText: '\u8BBE\u7F6E\u622A\u6B62\u65E5\u671F',
      cancelText: '\u53D6\u6D88', confirmText: '\u786E\u5B9A',
    );
    if (picked != null && context.mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(thought.deadline ?? now.add(const Duration(hours: 1))),
        helpText: '\u8BBE\u7F6E\u622A\u6B62\u65F6\u95F4',
        cancelText: '\u53D6\u6D88', confirmText: '\u786E\u5B9A',
      );
      if (time != null && context.mounted) {
        final deadline = DateTime(picked.year, picked.month, picked.day, time.hour, time.minute);
        context.read<ThoughtProvider>().setDeadline(thought.id, deadline);
      }
    }
  }

  Future<void> _editThought(BuildContext context, ThoughtRecord thought) async {
    final controller = TextEditingController(text: thought.text);
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('\u7F16\u8F91\u8BB0\u5F55',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx, controller.text),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(8)),
                      child: const Text('\u4FDD\u5B58',
                        style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 6, minLines: 3,
                style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.5),
                decoration: const InputDecoration(
                  hintText: '\u8F93\u5165\u5185\u5BB9...', border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (result != null && result.trim().isNotEmpty && result != thought.text && context.mounted) {
      context.read<ThoughtProvider>().editThoughtText(thought.id, result.trim());
    }
    controller.dispose();
  }

  void _confirmDelete(BuildContext context, ThoughtDocument document) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('\u5220\u9664\u8FD9\u4E2A\u4E3B\u9898\uFF1F',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
        content: Text(
          '${document.thoughtCount} \u6761\u8BB0\u5F55\u5C06\u88AB\u53D6\u6D88\u5173\u8054\u4F46\u4FDD\u7559\u3002',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('\u53D6\u6D88', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              _isDeleted = true;
              Navigator.pop(ctx);
              Navigator.pop(context);
              context.read<ThoughtProvider>().deleteDocument(document.id);
            },
            child: const Text('\u5220\u9664', style: TextStyle(color: Color(0xFFCF6679))),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}\u5206\u949F\u524D';
    if (diff.inHours < 24) return '${diff.inHours}\u5C0F\u65F6\u524D';
    if (diff.inDays < 7) return '${diff.inDays}\u5929\u524D';
    return DateFormat('M\u6708d\u65E5').format(date);
  }

  Color _categoryColor(String cat) {
    switch (cat) {
      case 'work': return AppColors.sage;
      case 'idea': return AppColors.amber;
      case 'learning': return const Color(0xFF8FAABE);
      case 'project': return const Color(0xFFB08EAD);
      case 'life': return const Color(0xFFA3C9A8);
      case 'reflection': return const Color(0xFFCBB89D);
      default: return AppColors.textTertiary;
    }
  }
}
