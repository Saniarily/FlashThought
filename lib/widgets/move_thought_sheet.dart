import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/thought_provider.dart';
import '../models/thought_record.dart';
import '../models/thought_document.dart';
import '../theme.dart';

/// A reusable bottom sheet to move a thought between topic documents.
/// Shows: current topic, list of other topics to move to, and "Create new topic".
class MoveThoughtSheet extends StatelessWidget {
  final ThoughtRecord thought;

  const MoveThoughtSheet({super.key, required this.thought});

  /// Show the sheet and return true if a move was performed.
  static Future<bool?> show(BuildContext context, ThoughtRecord thought) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MoveThoughtSheet(thought: thought),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThoughtProvider>();
    final allDocs = provider.documents;
    final currentDocId = thought.parentDocId;

    // Separate current doc from others
    ThoughtDocument? currentDoc;
    final otherDocs = <ThoughtDocument>[];
    for (final d in allDocs) {
      if (d.id == currentDocId) {
        currentDoc = d;
      } else {
        otherDocs.add(d);
      }
    }

    final sheetHeight = MediaQuery.of(context).size.height * 0.55;

    return Container(
      height: sheetHeight,
      decoration: const BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz_rounded,
                    size: 18, color: AppColors.sage),
                const SizedBox(width: 8),
                const Text(
                  'Move to...',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context, false),
                  child: const Icon(Icons.close_rounded,
                      size: 20, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),

          // Thought preview
          Container(
            margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              thought.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),

          // Current topic label
          if (currentDoc != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  const Text(
                    'Current:  ',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      currentDoc.topic,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.amber,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Divider(height: 0.5, color: AppColors.borderLight),
          ),

          // === Create new topic ===
          _ActionTile(
            icon: Icons.add_circle_outline_rounded,
            iconColor: AppColors.sage,
            title: 'Create new topic',
            subtitle: 'Split into its own topic document',
            onTap: () async {
              if (currentDocId == null) {
                Navigator.pop(context, false);
                return;
              }
              final provider =
                  context.read<ThoughtProvider>();
              final newDoc = await provider.moveThoughtToNewDoc(
                thoughtId: thought.id,
                fromDocId: currentDocId,
              );
              if (context.mounted) {
                Navigator.pop(context, true);
                if (newDoc != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Moved to new topic: ${newDoc.topic}'),
                    ),
                  );
                }
              }
            },
          ),

          // === Other topics list ===
          if (otherDocs.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                'EXISTING TOPICS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                  letterSpacing: 0.8,
                ),
              ),
            ),

          Expanded(
            child: otherDocs.isEmpty
                ? const Center(
                    child: Text(
                      'No other topics yet',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: otherDocs.length,
                    itemBuilder: (ctx, i) {
                      final doc = otherDocs[i];
                      return _ActionTile(
                        icon: Icons.folder_outlined,
                        iconColor: _categoryColor(doc.category),
                        title: doc.topic,
                        subtitle:
                            '${doc.categoryLabel} · ${doc.thoughtCount} thoughts',
                        onTap: () async {
                          if (currentDocId == null) {
                            Navigator.pop(context, false);
                            return;
                          }
                          final provider =
                              ctx.read<ThoughtProvider>();
                          final ok = await provider.moveThoughtToDoc(
                            thoughtId: thought.id,
                            fromDocId: currentDocId,
                            toDocId: doc.id,
                          );
                          if (ctx.mounted) {
                            Navigator.pop(context, true);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Moved to "${doc.topic}"'
                                      : 'Move failed',
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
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

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 17, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
