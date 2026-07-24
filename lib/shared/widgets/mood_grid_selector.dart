import 'package:flutter/material.dart';
import '../../core/constants/moods.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Inline 3x4 mood grid (as opposed to `mood_sheet.dart`'s bottom-sheet
/// variant), used on the Hablar composer.
class MoodGridSelector extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;
  final Color? inactiveBackground;

  const MoodGridSelector({
    super.key,
    required this.selected,
    required this.onSelect,
    this.inactiveBackground,
  });

  @override
  Widget build(BuildContext context) {
    final inactiveBg = inactiveBackground ?? AppColors.card;
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: kMoods.map((mood) {
        final active = mood.label == selected;
        return InkWell(
          onTap: () => onSelect(mood.label),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: active ? AppColors.primary : inactiveBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: active ? Colors.transparent : AppColors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(mood.emoji, style: const TextStyle(fontSize: 22, height: 1)),
                const SizedBox(height: 4),
                Text(
                  mood.label,
                  style: AppTextStyles.sans(
                    fontSize: 12,
                    color: active ? AppColors.primaryForeground : AppColors.foreground,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
