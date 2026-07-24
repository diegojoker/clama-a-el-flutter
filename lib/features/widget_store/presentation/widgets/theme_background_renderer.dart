import 'package:flutter/material.dart';
import '../../models/widget_theme.dart';

/// Single source of truth for "does this theme show a photo or a
/// solid/gradient fill" — every surface that paints a theme's background
/// (Widget Store grid, phone mockup, share-theme picker, share card) should
/// render through this widget instead of re-deciding it locally. That
/// duplication is exactly what caused Jardín/Amanecer Dorado/Mar en Calma to
/// render as flat color blocks in two of the four surfaces after
/// `previewImageUrl` was added — only two of the four call sites were
/// updated to check it.
///
/// Fills whatever box it's given (via an internal expanding [Stack]) — wrap
/// it in a [ClipRRect]/[Container] for rounded corners or a border, same as
/// before.
class ThemeBackgroundRenderer extends StatelessWidget {
  /// A live photo URL — when non-null, this renders instead of
  /// [gradientColors], with [overlayColor] painted on top for legibility.
  /// Falls back to [gradientColors] if the image fails to load.
  final String? previewImageUrl;

  /// Fallback (no image) or error-fallback (image failed) fill. Callers
  /// each have their own idea of "this theme's colors" — the shared
  /// [WidgetTheme.gradient] for most surfaces, but the phone mockup uses a
  /// separate Lovable-approved palette — so this widget takes the resolved
  /// list directly rather than a [WidgetTheme], and leaves picking the
  /// right source to the caller (see [ThemeBackgroundRenderer.forTheme] for
  /// the common case).
  final List<Color> gradientColors;

  /// Transparente: no fill at all, so whatever's behind (a checkerboard, a
  /// real wallpaper) shows through. Takes priority over [previewImageUrl].
  final bool isTransparent;

  final Color overlayColor;

  const ThemeBackgroundRenderer({
    super.key,
    required this.previewImageUrl,
    required this.gradientColors,
    this.isTransparent = false,
    this.overlayColor = const Color(0x66000000),
  });

  /// Convenience for the common case: every field read straight from the
  /// shared [WidgetTheme] model.
  factory ThemeBackgroundRenderer.forTheme(
    WidgetTheme theme, {
    Color overlayColor = const Color(0x66000000),
  }) {
    return ThemeBackgroundRenderer(
      previewImageUrl: theme.previewImageUrl,
      gradientColors: theme.gradient,
      isTransparent: theme.isTransparent,
      overlayColor: overlayColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isTransparent) return const SizedBox.shrink();

    if (previewImageUrl != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            previewImageUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _GradientFill(colors: gradientColors),
          ),
          DecoratedBox(decoration: BoxDecoration(color: overlayColor)),
        ],
      );
    }

    return _GradientFill(colors: gradientColors);
  }
}

class _GradientFill extends StatelessWidget {
  final List<Color> colors;

  const _GradientFill({required this.colors});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
    );
  }
}
