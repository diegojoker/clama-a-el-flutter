import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Compact banner on the home screen inviting the user into the Mural,
/// ported from `routes/home.tsx`'s "¿Alguien oró por ti hoy?" card. Deep
/// blue background with a pulsing gold border/glow to stand out — and, in
/// dark mode, a lighter blue so the card doesn't blend into the (similarly
/// navy) dark background.
class MuralCtaCard extends StatefulWidget {
  final VoidCallback onTap;

  const MuralCtaCard({super.key, required this.onTap});

  @override
  State<MuralCtaCard> createState() => _MuralCtaCardState();
}

class _MuralCtaCardState extends State<MuralCtaCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF2a5a8c) : const Color(0xFF1a3a5c);

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final glow = _pulse.value;
        return InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accent.withValues(alpha: 0.4 + glow * 0.6), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.15 + glow * 0.25),
                  blurRadius: 6 + glow * 10,
                  spreadRadius: glow * 2,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Alguien está orando por ti ahora 🙏',
              style: AppTextStyles.serif(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Descúbrelo →',
            style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}
