import 'package:flutter/material.dart';
import '../../../../core/constants/temas.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "Temas de hoy" horizontal carousel, ported from `routes/home.tsx`.
class TemasCarousel extends StatelessWidget {
  final ValueChanged<Tema> onTap;

  const TemasCarousel({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text('Temas de hoy', style: AppTextStyles.serif(fontSize: 18)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: kTemasHoy.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final tema = kTemasHoy[i];
              return GestureDetector(
                onTap: () => onTap(tema),
                child: Container(
                  width: 160,
                  height: 100,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    // Fallback shown while the photo loads, offline, or if
                    // it fails — matches the theme's original palette.
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: tema.gradient,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.network(
                          tema.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                        ),
                      ),
                      Positioned.fill(
                        child: Container(color: Colors.black.withValues(alpha: 0.4)),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Icon(tema.icon, color: Colors.white.withValues(alpha: 0.6), size: 28),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10,
                        child: Text(
                          tema.label,
                          style: AppTextStyles.serif(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
