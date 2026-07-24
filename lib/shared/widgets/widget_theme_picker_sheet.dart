import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../features/widget_store/models/widget_theme.dart';
import '../../features/widget_store/presentation/widgets/theme_background_renderer.dart';
import '../../features/widget_store/presentation/widgets/transparency_checkerboard.dart';

/// Bottom sheet listing [themes] (already filtered to whatever the caller
/// wants offered — e.g. only unlocked ones) as tappable swatches, returning
/// the chosen [WidgetTheme] or `null` if dismissed. Shared by the
/// "Compartir" theme step and the "Añadir widget" flow.
Future<WidgetTheme?> showWidgetThemePicker(
  BuildContext context, {
  required List<WidgetTheme> themes,
  String? selectedId,
  String title = 'Elige un tema',
}) {
  return showModalBottomSheet<WidgetTheme>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ThemePickerContent(themes: themes, selectedId: selectedId, title: title),
  );
}

class _ThemePickerContent extends StatelessWidget {
  final List<WidgetTheme> themes;
  final String? selectedId;
  final String title;

  const _ThemePickerContent({required this.themes, required this.selectedId, required this.title});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: themes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  // Square swatch + name label needs more headroom than
                  // 0.85 gives — that ratio only left ~12px under the
                  // swatch, less than an 11sp line actually renders at,
                  // which is what caused the bottom overflow.
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, i) {
                  final theme = themes[i];
                  return _ThemeTile(
                    theme: theme,
                    selected: theme.id == selectedId,
                    onTap: () => Navigator.of(context).pop(theme),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final WidgetTheme theme;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeTile({required this.theme, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final border = selected
        ? Border.all(color: AppColors.accent, width: 2.5)
        : theme.hasGoldBorder
            ? Border.all(color: AppColors.accent, width: 1.5)
            : Border.all(color: AppColors.border);

    final swatch = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: border),
      child: ThemeBackgroundRenderer.forTheme(theme),
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: theme.isTransparent
                ? ClipRRect(borderRadius: BorderRadius.circular(12), child: TransparencyCheckerboard(child: swatch))
                : swatch,
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              theme.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.sans(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
