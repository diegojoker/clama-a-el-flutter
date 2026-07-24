import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/mood_grid_selector.dart';
import 'onboarding_primary_button.dart';

/// Step 3: Mood inicial.
class StepMood extends StatelessWidget {
  final String name;
  final String? mood;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;

  const StepMood({
    super.key,
    required this.name,
    required this.mood,
    required this.onSelect,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final display = name.trim().isNotEmpty ? name.trim() : 'hijo de Dios';
    return Column(
      children: [
        Text(
          '¿Cómo te encuentras hoy, $display?',
          textAlign: TextAlign.center,
          style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600, height: 1.25),
        ),
        const SizedBox(height: 8),
        Text(
          'Tu versículo y tu guía se adaptarán a cómo te sientes',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: SingleChildScrollView(
            child: MoodGridSelector(selected: mood, onSelect: onSelect),
          ),
        ),
        OnboardingPrimaryButton(
          label: 'SIGUIENTE →',
          onTap: mood != null ? onNext : null,
        ),
      ],
    );
  }
}
