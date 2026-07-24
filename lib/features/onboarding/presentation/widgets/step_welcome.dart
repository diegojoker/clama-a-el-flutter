import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'onboarding_primary_button.dart';

/// Step 1: Bienvenida — logo, app name, Jeremías 33:3.
class StepWelcome extends StatelessWidget {
  final VoidCallback onNext;

  const StepWelcome({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Clama a Él',
                  style: AppTextStyles.serif(fontSize: 40, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Text(
                  'Clama a mí y te responderé.',
                  style: AppTextStyles.sans(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '— Jeremías 33:3',
                  style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground),
                ),
              ],
            ),
          ),
        ),
        OnboardingPrimaryButton(label: 'COMENZAR MI CAMINO →', onTap: onNext),
      ],
    );
  }
}
