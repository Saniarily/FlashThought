import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/thought_provider.dart';
import '../models/thought_record.dart';
import '../theme.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThoughtProvider>();
    final completed = provider.completedThoughts;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '\u6210\u5C31\u56DE\u987E',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w300,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    completed.isEmpty
                        ? '\u5B8C\u6210\u4EFB\u52A1\u540E\u5C06\u5728\u8FD9\u91CC\u6C47\u603B'
                        : '\u5DF2\u5B8C\u6210 ${completed.length} \u9879\u6210\u5C31',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (completed.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: _buildExportButton(context, completed),
              ),
            ),

          if (completed.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.emoji_events_outlined,
                        size: 28,
                        color: AppColors.amber,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      '\u8FD8\u6CA1\u6709\u5B8C\u6210\u7684\u4EFB\u52A1',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '\u5728\u65F6\u95F4\u7EBF\u6216\u4E3B\u9898\u4E2D\u70B9\u51FB\u2705\u5B8C\u6210\u4EFB\u52A1',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

          if (completed.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
              sliver: SliverList.builder(
                itemCount: completed.length,
                itemBuilder: (context, index) {
                  return _buildAchievementCard(context, completed[index]);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExportButton(
      BuildContext context, List<ThoughtRecord> completed) {
    return GestureDetector(
      onTap: () => _exportAchievements(context, completed),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.sageSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: AppColors.sage.withValues(alpha: 0.3), width: 0.5),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.copy_rounded, size: 16, color: AppColors.sage),
            SizedBox(width: 8),
            Text(
              '\u590D\u5236\u6210\u5C31\u6C47\u603B',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.sage,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementCard(BuildContext context, ThoughtRecord thought) {
    final createdStr = DateFormat('yyyy\u5E74M\u6708d\u65E5 HH:mm')
        .format(thought.timestamp);
    final completedStr = thought.completedAt != null
        ? DateFormat('yyyy\u5E74M\u6708d\u65E5 HH:mm')
            .format(thought.completedAt!)
        : '\u672A\u77E5';

    final duration = thought.completedAt?.difference(thought.timestamp);

    String durationStr = '';
    if (duration != null) {
      if (duration.inDays > 0) {
        durationStr = '\u7528\u65F6 ${duration.inDays} \u5929';
      } else if (duration.inHours > 0) {
        durationStr = '\u7528\u65F6 ${duration.inHours} \u5C0F\u65F6';
      } else {
        durationStr = '\u7528\u65F6 ${duration.inMinutes} \u5206\u949F';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status badge + category
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.sageSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        size: 12, color: AppColors.sage),
                    const SizedBox(width: 4),
                    const Text(
                      '\u5DF2\u5B8C\u6210',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.sage,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (thought.topic != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${thought.categoryEmoji} ${thought.topic}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              const Spacer(),
              if (durationStr.isNotEmpty)
                Text(
                  durationStr,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Thought content
          SelectableText(
            thought.text,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 12),

          // Timeline: created -> completed
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.textTertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$createdStr \u4EA7\u751F\u7075\u611F',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  margin: const EdgeInsets.only(left: 2.5),
                  width: 1,
                  height: 12,
                  color: AppColors.borderLight,
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.sage,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$completedStr \u5B8C\u6210\u6210\u5C31',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.sage,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _exportAchievements(
      BuildContext context, List<ThoughtRecord> completed) {
    final buffer = StringBuffer();
    buffer.writeln('\u{1F3C6} Flash Thought \u6210\u5C31\u6C47\u603B');
    buffer.writeln('\u2500' * 30);
    buffer.writeln('\u5171\u5B8C\u6210 ${completed.length} \u9879\u4EFB\u52A1\n');

    for (int i = 0; i < completed.length; i++) {
      final t = completed[i];
      final created = DateFormat('yyyy/MM/dd HH:mm').format(t.timestamp);
      final done = t.completedAt != null
          ? DateFormat('yyyy/MM/dd HH:mm').format(t.completedAt!)
          : '?';
      buffer.writeln('${i + 1}. ${t.text}');
      buffer.writeln('   \u{1F4A1} \u4EA7\u751F: $created');
      buffer.writeln('   \u2705 \u5B8C\u6210: $done');
      if (t.topic != null) buffer.writeln('   \u{1F4C1} \u4E3B\u9898: ${t.topic}');
      buffer.writeln();
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                color: Colors.white, size: 16),
            SizedBox(width: 8),
            Text('\u5DF2\u590D\u5236\u5230\u526A\u8D34\u677F'),
          ],
        ),
        duration: Duration(seconds: 2),
        margin: EdgeInsets.fromLTRB(20, 0, 20, 20),
      ),
    );
  }
}
