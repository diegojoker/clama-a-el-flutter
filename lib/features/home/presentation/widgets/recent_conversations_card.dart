import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/diario_entry.dart';
import '../../../diario/presentation/pages/diario_page.dart' show relativeDate;

/// "Conversaciones recientes" — up to 3 most recent Hablar entries, ported
/// from the reference app's `src/components/RecentConversations.tsx` (never
/// carried over to the Flutter Home page until now). Hidden entirely when
/// there's no history yet.
class RecentConversationsCard extends StatelessWidget {
  final List<DiarioEntry> entries;
  final VoidCallback onSeeAll;

  const RecentConversationsCard({super.key, required this.entries, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Conversaciones recientes',
                style: AppTextStyles.serif(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              GestureDetector(
                onTap: onSeeAll,
                child: Text(
                  'Ver todas →',
                  style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final entry in entries) ...[
            _RecentConversationRow(entry: entry),
            if (entry != entries.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _RecentConversationRow extends StatelessWidget {
  final DiarioEntry entry;

  const _RecentConversationRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
          child: Text(entry.moodEmoji, style: const TextStyle(fontSize: 15)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.content,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                relativeDate(entry.date),
                style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
