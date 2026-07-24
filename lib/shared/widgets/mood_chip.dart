import 'package:flutter/material.dart';
import '../../core/constants/moods.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class MoodChip extends StatelessWidget {
  final Mood? currentMood;
  final VoidCallback onTap;

  const MoodChip({super.key, required this.currentMood, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasMood = currentMood != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.accent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(currentMood?.emoji ?? '🙏', style: const TextStyle(fontSize: 16, height: 1)),
            const SizedBox(width: 6),
            Text(
              currentMood?.label ?? '¿Cómo te sientes?',
              style: AppTextStyles.sans(
                fontSize: 13,
                color: hasMood ? AppColors.foreground : AppColors.mutedForeground,
              ),
            ),
            const SizedBox(width: 2),
            Text(
              '›',
              style: AppTextStyles.sans(
                fontSize: 13,
                color: hasMood ? AppColors.foreground : AppColors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
