import 'package:flutter/material.dart';
import '../../core/constants/traditions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Bottom sheet to pick a Christian tradition — the profile screen's
/// equivalent of `showMoodSheet`. (Onboarding's `StepTradition` is a full
/// page, not a sheet, so it isn't reused here.)
Future<String?> showTraditionSheet(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _TraditionSheetContent(current: current),
  );
}

class _TraditionSheetContent extends StatelessWidget {
  final String? current;

  const _TraditionSheetContent({required this.current});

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
              '¿Cómo describes tu fe?',
              style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            for (final t in kTraditions) ...[
              InkWell(
                onTap: () => Navigator.of(context).pop(t.id),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: current == t.id ? AppColors.accent.withValues(alpha: 0.1) : AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: current == t.id ? AppColors.accent : AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Text(t.emoji, style: const TextStyle(fontSize: 22, height: 1)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(t.label, style: AppTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w500)),
                      ),
                      if (current == t.id) Icon(Icons.check_circle, size: 18, color: AppColors.accent),
                    ],
                  ),
                ),
              ),
              if (t != kTraditions.last) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
