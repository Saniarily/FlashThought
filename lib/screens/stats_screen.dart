import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/thought_provider.dart';
import '../theme.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _range = 'year'; // 'week' | 'month' | 'year'

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThoughtProvider>();
    final dailyCounts = provider.dailyThoughtCounts;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              '\u7EDF\u8BA1\u56DE\u987E',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w300,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '\u8BB0\u5F55\u4F60\u7684\u7075\u611F\u8F68\u8FF9',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textTertiary,
              ),
            ),

            const SizedBox(height: 20),

            // Summary cards
            _buildSummaryCards(provider),

            const SizedBox(height: 24),

            // Range selector
            Row(
              children: [
                const Text(
                  '\u7075\u611F\u70ED\u529B\u56FE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                _rangeChip('\u5468', 'week'),
                const SizedBox(width: 6),
                _rangeChip('\u6708', 'month'),
                const SizedBox(width: 6),
                _rangeChip('\u5E74', 'year'),
              ],
            ),
            const SizedBox(height: 12),

            // Heatmap
            _buildHeatmap(dailyCounts),

            const SizedBox(height: 16),
            // Legend
            _buildLegend(),

            const SizedBox(height: 28),

            // Category breakdown
            _buildCategoryBreakdown(provider),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(ThoughtProvider provider) {
    return Row(
      children: [
        _summaryCard(
          '\u603B\u8BB0\u5F55',
          '${provider.totalThoughts}',
          AppColors.sage,
          Icons.edit_note_rounded,
        ),
        const SizedBox(width: 10),
        _summaryCard(
          '\u5DF2\u5B8C\u6210',
          '${provider.completedCount}',
          AppColors.amber,
          Icons.check_circle_outline_rounded,
        ),
        const SizedBox(width: 10),
        _summaryCard(
          '\u4E3B\u9898\u6570',
          '${provider.totalDocuments}',
          const Color(0xFF8FAABE),
          Icons.folder_outlined,
        ),
      ],
    );
  }

  Widget _summaryCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rangeChip(String label, String value) {
    final selected = _range == value;
    return GestureDetector(
      onTap: () => setState(() => _range = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.sage : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildHeatmap(Map<DateTime, int> dailyCounts) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int totalDays;
    switch (_range) {
      case 'week':
        totalDays = 7;
        break;
      case 'month':
        totalDays = 30;
        break;
      default:
        totalDays = 365;
    }

    final startDate = today.subtract(Duration(days: totalDays - 1));
    final maxCount = dailyCounts.values.isEmpty
        ? 1
        : dailyCounts.values.reduce((a, b) => a > b ? a : b);

    if (_range == 'year') {
      return _buildYearHeatmap(startDate, today, dailyCounts, maxCount);
    }

    // Week/Month: simple grid
    final cells = <Widget>[];
    for (int i = 0; i < totalDays; i++) {
      final date = startDate.add(Duration(days: i));
      final count = dailyCounts[date] ?? 0;
      cells.add(_heatmapCell(count, maxCount, date));
    }

    return Wrap(
      spacing: 3,
      runSpacing: 3,
      children: cells,
    );
  }

  Widget _buildYearHeatmap(DateTime start, DateTime end,
      Map<DateTime, int> counts, int maxCount) {
    // GitHub-style: 53 columns (weeks) x 7 rows (days)
    // Adjust start to the previous Sunday
    final adjustedStart = start.subtract(Duration(days: start.weekday % 7));
    final totalDays = end.difference(adjustedStart).inDays + 1;
    final weeks = (totalDays / 7).ceil();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day labels
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day-of-week labels
              Column(
                children: [
                  const SizedBox(height: 16), // month label space
                  for (int d = 0; d < 7; d++)
                    SizedBox(
                      height: 13,
                      child: d % 2 == 1
                          ? Text(
                              ['\u65E5', '\u4E00', '\u4E8C', '\u4E09', '\u56DB', '\u4E94', '\u516D'][d],
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.textTertiary,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
              const SizedBox(width: 4),
              // Weeks grid
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(weeks, (weekIdx) {
                  return Column(
                    children: [
                      // Month label (show at the first week of each month)
                      SizedBox(
                        height: 16,
                        child: _monthLabel(adjustedStart, weekIdx),
                      ),
                      // 7 day cells
                      ...List.generate(7, (dayIdx) {
                        final dayOffset = weekIdx * 7 + dayIdx;
                        final date =
                            adjustedStart.add(Duration(days: dayOffset));
                        if (date.isAfter(end)) {
                          return const SizedBox(width: 13, height: 13);
                        }
                        final count = counts[date] ?? 0;
                        return Padding(
                          padding: const EdgeInsets.all(1.5),
                          child: _heatmapCell(count, maxCount, date,
                              size: 10),
                        );
                      }),
                    ],
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthLabel(DateTime start, int weekIdx) {
    final firstDayOfWeek = start.add(Duration(days: weekIdx * 7));
    if (firstDayOfWeek.day <= 7) {
      final months = [
        '', '1\u6708', '2\u6708', '3\u6708', '4\u6708', '5\u6708', '6\u6708',
        '7\u6708', '8\u6708', '9\u6708', '10\u6708', '11\u6708', '12\u6708',
      ];
      return Text(
        months[firstDayOfWeek.month],
        style: const TextStyle(fontSize: 9, color: AppColors.textTertiary),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _heatmapCell(int count, int maxCount, DateTime date, {double size = 20}) {
    Color color;
    if (count == 0) {
      color = AppColors.surfaceAlt;
    } else {
      final intensity = (count / maxCount).clamp(0.0, 1.0);
      if (intensity < 0.25) {
        color = const Color(0xFFD5E8D4);
      } else if (intensity < 0.5) {
        color = const Color(0xFFA8D5A2);
      } else if (intensity < 0.75) {
        color = const Color(0xFF6BBF59);
      } else {
        color = const Color(0xFF2E7D32);
      }
    }

    return Tooltip(
      message: '${date.month}/${date.day}: $count \u6761\u8BB0\u5F55',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Text(
          '\u5C11',
          style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
        ),
        const SizedBox(width: 4),
        _legendBox(AppColors.surfaceAlt),
        _legendBox(const Color(0xFFD5E8D4)),
        _legendBox(const Color(0xFFA8D5A2)),
        _legendBox(const Color(0xFF6BBF59)),
        _legendBox(const Color(0xFF2E7D32)),
        const SizedBox(width: 4),
        const Text(
          '\u591A',
          style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
        ),
      ],
    );
  }

  Widget _legendBox(Color color) {
    return Container(
      width: 10,
      height: 10,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildCategoryBreakdown(ThoughtProvider provider) {
    final stats = provider.categoryStats;
    if (stats.isEmpty) return const SizedBox.shrink();

    final total = stats.values.fold<int>(0, (s, v) => s + v);
    final catLabels = {
      'work': '\u5DE5\u4F5C',
      'life': '\u751F\u6D3B',
      'idea': '\u7075\u611F',
      'learning': '\u5B66\u4E60',
      'project': '\u9879\u76EE',
      'reflection': '\u601D\u8003',
    };
    final catColors = {
      'work': AppColors.sage,
      'idea': AppColors.amber,
      'learning': const Color(0xFF8FAABE),
      'project': const Color(0xFFB08EAD),
      'life': const Color(0xFFA3C9A8),
      'reflection': const Color(0xFFCBB89D),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '\u5206\u7C7B\u5206\u5E03',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textTertiary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Column(
            children: stats.entries.map((e) {
              final pct = total > 0 ? e.value / total : 0.0;
              final color = catColors[e.key] ?? AppColors.textTertiary;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 50,
                      child: Text(
                        catLabels[e.key] ?? e.key,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: pct,
                          backgroundColor: AppColors.surfaceAlt,
                          color: color,
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${e.value}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
