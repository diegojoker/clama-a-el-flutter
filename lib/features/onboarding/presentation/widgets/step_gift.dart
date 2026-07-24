import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'onboarding_primary_button.dart';

/// Step 7: Regalo de 30 gracias, with a staggered falling-stars animation,
/// ported from `GiftStep` in `routes/onboarding.tsx`.
class StepGift extends StatefulWidget {
  final String name;
  final int graciasBalance;
  final VoidCallback onFinish;

  const StepGift({super.key, required this.name, required this.graciasBalance, required this.onFinish});

  @override
  State<StepGift> createState() => _StepGiftState();
}

class _Star {
  final double size;
  final double leftFraction;
  final double delayFraction;
  final double durationFraction;

  const _Star({
    required this.size,
    required this.leftFraction,
    required this.delayFraction,
    required this.durationFraction,
  });
}

class _StepGiftState extends State<StepGift> with SingleTickerProviderStateMixin {
  static const _totalMs = 3600;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  )..forward();

  late final List<_Star> _stars = List.generate(8, (i) {
    final size = 12 + ((i * 3) % 13);
    final left = 6 + ((i * 13) % 88);
    final delayMs = i * 180;
    return _Star(
      size: size.toDouble(),
      leftFraction: left / 100,
      delayFraction: delayMs / _totalMs,
      durationFraction: 2000 / _totalMs,
    );
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final display = widget.name.trim().isNotEmpty ? widget.name.trim() : 'amigo';
    return Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Stack(
                    children: _stars.map((star) {
                      final end = (star.delayFraction + star.durationFraction).clamp(0.0, 1.0);
                      double t = 0;
                      if (_controller.value >= star.delayFraction && _controller.value <= end) {
                        t = (_controller.value - star.delayFraction) / star.durationFraction;
                      } else if (_controller.value > end) {
                        t = 1;
                      }
                      final opacity = t < 0.2 ? (t / 0.2) : (t >= 1 ? 0.0 : (1 - (t - 0.2) / 0.8));
                      return Positioned(
                        left: constraints.maxWidth * star.leftFraction,
                        top: t * 260 - 20,
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Transform.rotate(
                            angle: t * 3.14,
                            child: Text('⭐', style: TextStyle(fontSize: star.size, color: AppColors.accent)),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              );
            },
          ),
        ),
        Column(
          children: [
            const SizedBox(height: 32),
            Text(
              '¡$display, te regalamos',
              textAlign: TextAlign.center,
              style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${widget.graciasBalance}',
                  style: AppTextStyles.sans(fontSize: 72, fontWeight: FontWeight.w700, color: AppColors.accent, height: 1),
                ),
                const SizedBox(width: 8),
                const Text('⭐', style: TextStyle(fontSize: 36)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'gracias de bienvenida',
              style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Úsalas para hablar con tu guía espiritual, descubrir versículos especiales y personalizar tu experiencia.',
                textAlign: TextAlign.center,
                style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
              ),
            ),
            const Spacer(),
            OnboardingPrimaryButton(label: 'COMENZAR MI CAMINO ✨', onTap: widget.onFinish),
          ],
        ),
      ],
    );
  }
}
