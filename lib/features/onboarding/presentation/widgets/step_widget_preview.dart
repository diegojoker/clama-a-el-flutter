import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';
import 'onboarding_primary_button.dart';

/// Step 6: Preview del widget, ported from `WidgetStep` in
/// `routes/onboarding.tsx`. Shows [verse] — picked by the mood chosen in
/// step 3 — instead of a single hardcoded verse.
class StepWidgetPreview extends StatelessWidget {
  final Verse verse;
  final VoidCallback onSkip;
  final VoidCallback onGoWidgets;

  const StepWidgetPreview({super.key, required this.verse, required this.onSkip, required this.onGoWidgets});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Lleva la Palabra contigo',
          textAlign: TextAlign.center,
          style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Añade el versículo del día a tu pantalla de inicio — gratis',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2C1810), AppColors.primary],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VERSÍCULO DEL DÍA',
                        style: AppTextStyles.sans(
                          fontSize: 10,
                          letterSpacing: 2,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"${verse.text}"',
                        style: AppTextStyles.serif(fontSize: 18, height: 1.35, color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        verse.reference,
                        style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Clama a Él',
                        style: AppTextStyles.sans(fontSize: 10, color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ..._kSteps.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              margin: const EdgeInsets.only(top: 1),
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                              child: Text(
                                '${entry.key + 1}',
                                style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(entry.value, style: AppTextStyles.sans(fontSize: 13))),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        OnboardingPrimaryButton(label: 'VER TODOS LOS WIDGETS →', onTap: onGoWidgets),
        const SizedBox(height: 8),
        TextButton(
          onPressed: onSkip,
          child: Text('Hacer después', style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground)),
        ),
      ],
    );
  }
}

const _kSteps = [
  'Mantén presionada tu pantalla',
  'Toca el ícono +',
  'Busca "Clama a Él"',
];
