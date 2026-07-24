import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/conversation_group.dart';
import '../pages/diario_page.dart' show relativeDate;

/// Tappable summary card for one [ConversationGroup] in the Diario list.
class ConversationGroupCard extends StatelessWidget {
  final ConversationGroup conversation;
  final VoidCallback onTap;

  const ConversationGroupCard({super.key, required this.conversation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final firstMoodEmoji = conversation.entries.first.moodEmoji;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
              child: Text(firstMoodEmoji, style: const TextStyle(fontSize: 17)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${relativeDate(conversation.date)} · ${conversation.messageCount} mensajes',
                    style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}
