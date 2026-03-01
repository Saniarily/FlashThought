import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/thought_provider.dart';
import '../models/thought_record.dart';
import '../widgets/quick_capture_overlay.dart';
import '../widgets/move_thought_sheet.dart';
import '../widgets/confetti_overlay.dart';
import '../theme.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThoughtProvider>();
    final thoughts = _searchQuery.isEmpty
        ? provider.thoughts
        : provider.searchThoughts(_searchQuery);
    final grouped = _groupByDate(thoughts);

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Flash Thought',
                    style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w300,
                      color: AppColors.textPrimary, letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    provider.totalThoughts == 0
                        ? '\u6355\u6349\u4F60\u7684\u7075\u5149\u4E00\u73B0'
                        : '\u5DF2\u8BB0\u5F55 ${provider.totalThoughts} \u6761\u60F3\u6CD5',
                    style: const TextStyle(
                      fontSize: 13, color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: '\u641C\u7D22...',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(left: 12, right: 8),
                    child: Icon(Icons.search_rounded, size: 18, color: AppColors.textTertiary),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textTertiary),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          // Category pills
          if (_searchQuery.isEmpty && provider.categoryStats.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                child: _buildCategoryPills(provider),
              ),
            ),

          // Empty state
          if (thoughts.isEmpty)
            SliverFillRemaining(child: _buildEmptyState(context)),

          // Grouped thoughts
          ...grouped.entries.expand((entry) {
            return [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary, letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _buildThoughtTile(ctx, entry.value[i]),
                    childCount: entry.value.length,
                  ),
                ),
              ),
            ];
          }),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildCategoryPills(ThoughtProvider provider) {
    final stats = provider.categoryStats;
    return Wrap(
      spacing: 8, runSpacing: 6,
      children: stats.entries.map((e) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderLight, width: 0.5),
          ),
          child: Text(
            '\u25CF ${_categoryLabel(e.key)}  ${e.value}',
            style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: AppColors.sageSoft, borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.edit_note_rounded, size: 28, color: AppColors.sage),
          ),
          const SizedBox(height: 20),
          const Text(
            '\u8FD8\u6CA1\u6709\u8BB0\u5F55',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          const Text(
            '\u70B9\u51FB + \u6355\u6349\u4F60\u7684\u7B2C\u4E00\u4E2A\u60F3\u6CD5',
            style: TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => QuickCaptureOverlay.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.sage, borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '\u7ACB\u5373\u8BB0\u5F55',
                style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildThoughtTile(BuildContext context, ThoughtRecord thought) {
    final time = DateFormat('HH:mm').format(thought.timestamp);
    final isMerged = thought.status == 'merged';
    final hasParent = thought.parentDocId != null;
    final isCompleted = thought.isCompleted;

    return Dismissible(
      key: Key(thought.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        context.read<ThoughtProvider>().deleteThought(thought.id);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.textTertiary, size: 20),
      ),
      child: GestureDetector(
        onLongPress: hasParent ? () => MoveThoughtSheet.show(context, thought) : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 1),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.borderLight, width: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Complete button
              GestureDetector(
                onTap: () => _toggleComplete(context, thought),
                child: Padding(
                  padding: const EdgeInsets.only(top: 1, right: 8),
                  child: isCompleted
                      ? const Icon(Icons.check_circle_rounded, size: 20, color: AppColors.sage)
                      : Icon(Icons.radio_button_unchecked_rounded, size: 20,
                          color: thought.isUrgent
                              ? const Color(0xFFCF6679)
                              : AppColors.textTertiary.withValues(alpha: 0.4)),
                ),
              ),

              // Time column
              SizedBox(
                width: 38,
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w400,
                    color: isCompleted ? AppColors.textTertiary : AppColors.textTertiary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),

              // Category dot
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 10),
                child: Container(
                  width: 7, height: 7,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.sage.withValues(alpha: 0.4)
                        : (isMerged ? AppColors.amber : AppColors.sage),
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thought text (selectable)
                    SelectableText(
                      thought.text,
                      style: TextStyle(
                        fontSize: 14, height: 1.5, fontWeight: FontWeight.w400,
                        color: isCompleted
                            ? AppColors.textTertiary
                            : AppColors.textPrimary,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textTertiary,
                      ),
                      maxLines: 3,
                    ),

                    // DDL badge
                    if (thought.deadline != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _buildDeadlineBadge(thought),
                      ),

                    // Meta row
                    if (thought.topic != null || thought.keywords.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6, runSpacing: 4,
                          children: [
                            if (thought.topic != null)
                              _metaTag(thought.topic!, isTopic: true),
                            ...thought.keywords.take(3).map((k) => _metaTag(k)),
                          ],
                        ),
                      ),

                    // AI Suggestion (selectable)
                    if (thought.aiSuggestion != null && thought.aiSuggestion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.2), width: 0.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(Icons.lightbulb_rounded, size: 13, color: AppColors.amber),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: SelectableText(
                                  thought.aiSuggestion!,
                                  style: const TextStyle(
                                    fontSize: 12, color: AppColors.amber, height: 1.45,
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

              // Action buttons
              Column(
                children: [
                  // DDL button
                  GestureDetector(
                    onTap: () => _setDeadline(context, thought),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, top: 0),
                      child: Icon(
                        Icons.schedule_rounded, size: 16,
                        color: thought.deadline != null
                            ? AppColors.amber
                            : AppColors.textTertiary.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Edit button
                  GestureDetector(
                    onTap: () => _editThought(context, thought),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(Icons.edit_outlined, size: 14,
                          color: AppColors.textTertiary.withValues(alpha: 0.4)),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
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
      // Trigger confetti!
      ConfettiOverlay.show(context);
    }
  }

  Future<void> _setDeadline(BuildContext context, ThoughtRecord thought) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: thought.deadline ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: '\u8BBE\u7F6E\u622A\u6B62\u65E5\u671F',
      cancelText: thought.deadline != null ? '\u6E05\u9664\u622A\u6B62\u65F6\u95F4' : '\u53D6\u6D88',
      confirmText: '\u786E\u5B9A',
    );

    if (picked != null && context.mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
            thought.deadline ?? now.add(const Duration(hours: 1))),
        helpText: '\u8BBE\u7F6E\u622A\u6B62\u65F6\u95F4',
        cancelText: '\u53D6\u6D88',
        confirmText: '\u786E\u5B9A',
      );
      if (time != null && context.mounted) {
        final deadline = DateTime(
            picked.year, picked.month, picked.day, time.hour, time.minute);
        context.read<ThoughtProvider>().setDeadline(thought.id, deadline);
      }
    } else if (picked == null && thought.deadline != null && context.mounted) {
      // Clear deadline if user selected "清除截止时间"
      // Note: we handle this via a bottom sheet instead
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
                  const Text(
                    '\u7F16\u8F91\u8BB0\u5F55',
                    style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx, controller.text),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.sage,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '\u4FDD\u5B58',
                        style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 6,
                minLines: 3,
                style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.5),
                decoration: const InputDecoration(
                  hintText: '\u8F93\u5165\u5185\u5BB9...',
                  border: OutlineInputBorder(),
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

  Widget _metaTag(String text, {bool isTopic = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isTopic ? AppColors.sageSoft : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: isTopic ? AppColors.sage : AppColors.textTertiary,
          fontWeight: isTopic ? FontWeight.w500 : FontWeight.w400,
        ),
      ),
    );
  }

  Map<String, List<ThoughtRecord>> _groupByDate(List<ThoughtRecord> thoughts) {
    final map = <String, List<ThoughtRecord>>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final t in thoughts) {
      final date = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      String label;
      if (date == today) {
        label = '\u4ECA\u5929';
      } else if (date == yesterday) {
        label = '\u6628\u5929';
      } else if (now.difference(date).inDays < 7) {
        final weekdays = ['\u5468\u65E5', '\u5468\u4E00', '\u5468\u4E8C', '\u5468\u4E09', '\u5468\u56DB', '\u5468\u4E94', '\u5468\u516D'];
        label = weekdays[date.weekday % 7];
      } else {
        label = '${date.month}\u6708${date.day}\u65E5';
      }
      map.putIfAbsent(label, () => []).add(t);
    }
    return map;
  }

  String _categoryLabel(String cat) {
    switch (cat) {
      case 'work': return '\u5DE5\u4F5C';
      case 'life': return '\u751F\u6D3B';
      case 'idea': return '\u7075\u611F';
      case 'learning': return '\u5B66\u4E60';
      case 'project': return '\u9879\u76EE';
      case 'reflection': return '\u601D\u8003';
      default: return '\u968F\u8BB0';
    }
  }
}
