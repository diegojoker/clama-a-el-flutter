import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'mood_grid_selector.dart';

/// Bottom sheet with the 3x4 mood grid, ported from the `Sheet` in
/// `routes/home.tsx`.
Future<String?> showMoodSheet(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MoodSheetContent(current: current),
  );
}

class _MoodSheetContent extends StatelessWidget {
  final String? current;

  const _MoodSheetContent({required this.current});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Cómo te sientes ahora?',
              style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            MoodGridSelector(
              selected: current,
              inactiveBackground: AppColors.background,
              onSelect: (label) => Navigator.of(context).pop(label),
            ),
          ],
        ),
      ),
    );
  }
}
