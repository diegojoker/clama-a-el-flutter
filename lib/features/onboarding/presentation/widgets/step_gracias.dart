import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'onboarding_primary_button.dart';

/// Step 5: Explicación de las gracias, ported from `GraciasStep` in
/// `routes/onboarding.tsx` — a pulsing coin plus two info blocks (how to
/// earn / what to spend on).
class StepGracias extends StatefulWidget {
  final VoidCallback onNext;

  const StepGracias({super.key, required this.onNext});

  @override
  State<StepGracias> createState() => _StepGraciasState();
}

class _StepGraciasState extends State<StepGracias> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            return Transform.scale(
              scale: 1 + t * 0.06,
              child: Opacity(opacity: 0.75 + t * 0.25, child: child),
            );
          },
          child: const Text('⭐', style: TextStyle(fontSize: 64, height: 1)),
        ),
        const SizedBox(height: 16),
        Text(
          'Las gracias son tus monedas',
          textAlign: TextAlign.center,
          style: AppTextStyles.serif(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'Gánalas haciendo cosas buenas. Úsalas para recibir más.',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _InfoBlock(
                background: const Color(0xFFF0FAF4),
                title: '✅ Cómo ganarlas',
                titleColor: const Color(0xFF166534),
                items: const [
                  'Orar cada día +5',
                  'Orar por alguien +1',
                  'Compartir un versículo +1',
                  'Invitar un amigo +10',
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InfoBlock(
                background: const Color(0xFFF0F4FA),
                title: '✨ Para qué usarlas',
                titleColor: AppColors.primary,
                items: const [
                  'Hablar con tu guía',
                  'Versículos especiales',
                  'Temas del día',
                  'Fondos de widget',
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Como monedas de fe — cuanto más das, más recibes.',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(
            fontSize: 12,
            fontStyle: FontStyle.italic,
            color: AppColors.mutedForeground,
          ),
        ),
        const Spacer(),
        OnboardingPrimaryButton(label: 'ENTENDIDO →', onTap: widget.onNext),
      ],
    );
  }
}

class _InfoBlock extends StatelessWidget {
  final Color background;
  final String title;
  final Color titleColor;
  final List<String> items;

  const _InfoBlock({
    required this.background,
    required this.title,
    required this.titleColor,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w700, color: titleColor),
          ),
          const SizedBox(height: 6),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('• $item', style: AppTextStyles.sans(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
