import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/thought_provider.dart';
import '../models/thought_record.dart';
import '../widgets/quick_capture_overlay.dart';
import '../widgets/move_thought_sheet.dart';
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

    // Group by date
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
                      fontSize: 26,
                      fontWeight: FontWeight.w300,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    provider.totalThoughts == 0
                        ? 'Capture your fleeting ideas'
                        : '${provider.totalThoughts} thoughts captured',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w400,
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
                  hintText: 'Search...',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(left: 12, right: 8),
                    child: Icon(Icons.search_rounded,
                        size: 18, color: AppColors.textTertiary),
                  ),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded,
                              size: 16, color: AppColors.textTertiary),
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
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                      letterSpacing: 0.8,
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

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildCategoryPills(ThoughtProvider provider) {
    final stats = provider.categoryStats;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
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
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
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
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.sageSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              size: 28,
              color: AppColors.sage,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No thoughts yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap + to capture your first idea',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => QuickCaptureOverlay.show(context),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.sage,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Capture now',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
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

    return Dismissible(
      key: Key(thought.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        context.read<ThoughtProvider>().deleteThought(thought.id);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.textTertiary, size: 20),
      ),
      child: GestureDetector(
        onLongPress: hasParent
            ? () => MoveThoughtSheet.show(context, thought)
            : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 1),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 0),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.borderLight, width: 0.5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Time column
              SizedBox(
                width: 42,
                child: Text(
                  time,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w400,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),

              // Category dot
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 12),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isMerged ? AppColors.amber : AppColors.sage,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thought text
                    Text(
                      thought.text,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.5,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Meta row: topic + keywords
                    if (thought.topic != null || thought.keywords.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (thought.topic != null)
                              _metaTag(thought.topic!, isTopic: true),
                            ...thought.keywords.take(3).map(
                                  (k) => _metaTag(k),
                                ),
                          ],
                        ),
                      ),

                    // AI Suggestion (Action Nudge)
                    if (thought.aiSuggestion != null &&
                        thought.aiSuggestion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(8),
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
                                  size: 13,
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
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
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

              // Move button (visible indicator)
              if (hasParent)
                GestureDetector(
                  onTap: () => MoveThoughtSheet.show(context, thought),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 4, top: 2),
                    child: Icon(
                      Icons.swap_horiz_rounded,
                      size: 16,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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

  Map<String, List<ThoughtRecord>> _groupByDate(
      List<ThoughtRecord> thoughts) {
    final map = <String, List<ThoughtRecord>>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final t in thoughts) {
      final date =
          DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      String label;
      if (date == today) {
        label = 'Today';
      } else if (date == yesterday) {
        label = 'Yesterday';
      } else if (now.difference(date).inDays < 7) {
        label = DateFormat('EEEE').format(date);
      } else {
        label = DateFormat('MMM d').format(date);
      }
      map.putIfAbsent(label, () => []).add(t);
    }
    return map;
  }

  String _categoryLabel(String cat) {
    switch (cat) {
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
