import 'package:flutter/material.dart';
import '../../../../core/constants/traditions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'onboarding_primary_button.dart';

/// Step 4: Tradición cristiana.
class StepTradition extends StatelessWidget {
  final String? tradition;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;

  const StepTradition({super.key, required this.tradition, required this.onSelect, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '¿Cómo describes tu fe?',
          textAlign: TextAlign.center,
          style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Para acompañarte mejor en tu camino',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: ListView(
            children: kTraditions.map((t) {
              final active = tradition == t.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => onSelect(t.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFF0F4F8) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: active ? AppColors.primary : AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Text(t.emoji, style: const TextStyle(fontSize: 24, height: 1)),
                        const SizedBox(width: 12),
                        Text(t.label, style: AppTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        OnboardingPrimaryButton(
          label: 'SIGUIENTE →',
          onTap: tradition != null ? onNext : null,
        ),
      ],
    );
  }
}
