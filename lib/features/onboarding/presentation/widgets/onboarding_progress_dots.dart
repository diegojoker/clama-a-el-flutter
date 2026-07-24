import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// 7-dot progress indicator, ported from `routes/onboarding.tsx`'s header:
/// the active dot stretches into a pill, completed dots stay gold, and
/// upcoming ones are a muted beige.
class OnboardingProgressDots extends StatelessWidget {
  final int step;
  final int totalSteps;

  const OnboardingProgressDots({super.key, required this.step, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (i) {
        final active = i == step;
        final completed = i <= step;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 22 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: completed ? AppColors.accent : AppColors.border,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}
