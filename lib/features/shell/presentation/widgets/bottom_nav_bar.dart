import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class BottomNavItem {
  final IconData icon;
  final String label;

  const BottomNavItem({required this.icon, required this.label});
}

/// Index of the "Widgets" tab — it has no resident page in [RootShell]'s
/// `IndexedStack`; tapping it pushes [WidgetStorePage] on top of the current
/// tab instead of switching to it, since conversation history now lives on
/// Home and no longer needs its own tab.
const kWidgetsTabIndex = 4;

/// Bottom navigation bar with the app's 6 tabs, ported from
/// `src/components/BottomNav.tsx` (Diario replaced by Widgets — history
/// moved to Home's "Conversaciones recientes" card).
const List<BottomNavItem> kBottomNavItems = [
  BottomNavItem(icon: Icons.auto_stories_outlined, label: 'Hoy'),
  BottomNavItem(icon: Icons.explore_outlined, label: 'Explorar'),
  BottomNavItem(icon: Icons.star_outline, label: 'Gracias'),
  BottomNavItem(icon: Icons.volunteer_activism_outlined, label: 'Mural'),
  BottomNavItem(icon: Icons.grid_view_rounded, label: 'Widgets'),
  BottomNavItem(icon: Icons.settings_outlined, label: 'Ajustes'),
];

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(kBottomNavItems.length, (i) {
            final item = kBottomNavItems[i];
            final active = i == currentIndex;
            final color = active ? AppColors.foreground : AppColors.mutedForeground;
            return Expanded(
              child: InkWell(
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.icon, size: 22, color: color),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: AppTextStyles.sans(
                          fontSize: 10,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
