import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

const _kWeekLetters = ['D', 'L', 'M', 'M', 'J', 'V', 'S'];

/// "Tu camino de hoy" — weekly streak calendar, ported from `routes/home.tsx`.
class StreakCalendar extends StatelessWidget {
  final int streak;
  final bool todayCompleted;
  final VoidCallback onDiscover;

  const StreakCalendar({
    super.key,
    required this.streak,
    required this.onDiscover,
    this.todayCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    // JS Date#getDay(): Sunday=0..Saturday=6. Dart's DateTime.weekday is
    // Monday=1..Sunday=7, so `weekday % 7` maps Sunday to 0 to match.
    final todayIdx = DateTime.now().weekday % 7;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            'Hay algo esperándote hoy 🎁',
            textAlign: TextAlign.center,
            style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(7, (i) {
              final isToday = i == todayIdx;
              final isCompleted = (isToday && todayCompleted) || (!isToday && i < todayIdx && (todayIdx - i) <= streak);

              Color? bg;
              Color borderColor = AppColors.border;
              Color textColor = AppColors.mutedForeground;
              double borderWidth = 1;

              if (isCompleted) {
                bg = AppColors.accent;
                textColor = Colors.white;
                borderColor = Colors.transparent;
              } else if (isToday) {
                borderColor = AppColors.accent;
                borderWidth = 2;
                textColor = AppColors.foreground;
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
                  child: Text(
                    _kWeekLetters[i],
                    style: AppTextStyles.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '⭐ +5 gracias al completar',
              style: AppTextStyles.sans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.badgeText,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: onDiscover,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: Text(
                'Descubrir →',
                style: AppTextStyles.sans(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
