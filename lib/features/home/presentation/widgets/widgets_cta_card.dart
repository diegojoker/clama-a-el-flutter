import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Compact banner on the home screen inviting the user into the Widget
/// Store, shown below the verse-of-day card.
class WidgetsCtaCard extends StatelessWidget {
  final VoidCallback onTap;

  const WidgetsCtaCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.accent, width: 1.5),
        ),
        child: Row(
          children: [
            const Text('🎨', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Personaliza tu widget del día',
                style: AppTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF2c1810)),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Ver temas →',
              style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}
