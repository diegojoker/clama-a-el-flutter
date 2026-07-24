import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/verse.dart';
import '../../features/widget_store/data/widget_theme_catalog.dart';
import '../../features/widget_store/models/widget_theme.dart';
import '../../features/widget_store/presentation/widgets/theme_background_renderer.dart';

/// The two share-image shapes offered from the "Compartir" sheet — a square
/// post (1080x1080) and a taller Stories-style canvas (1080x1920).
enum ShareImageFormat { square, stories }

/// Square or Stories-shaped card rendered off-screen and captured to PNG for
/// "Compartir" — see [VerseShareService]. Colored to match the [theme]
/// picked in the share sheet (same palette as the actual widget), with
/// large serif verse text (free to wrap across several lines rather than
/// shrink), a reference line, and a brand logo pinned to the bottom-right
/// corner above a thin divider.
class VerseShareCard extends StatelessWidget {
  final Verse verse;
  final WidgetTheme theme;
  final ShareImageFormat format;

  static const _kWidth = 1080.0;
  static const _kSquareHeight = 1080.0;
  static const _kStoriesHeight = 1920.0;

  VerseShareCard({
    super.key,
    required this.verse,
    WidgetTheme? theme,
    this.format = ShareImageFormat.square,
  }) : theme = theme ?? kWidgetThemes.first;

  bool get _isStories => format == ShareImageFormat.stories;

  @override
  Widget build(BuildContext context) {
    // Transparente has no fill — a layered shadow keeps the text legible
    // whatever ends up behind it once shared, same treatment as the native
    // widget and the phone mockup preview.
    final textShadows = theme.isTransparent ? kTransparentTextShadows : null;
    final height = _isStories ? _kStoriesHeight : _kSquareHeight;

    return SizedBox(
      width: _kWidth,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ThemeBackgroundRenderer.forTheme(theme),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 80, vertical: _isStories ? 140 : 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Verse + reference occupy the bulk of the card's height —
                // sized via flex (not a fixed height) so it scales with the
                // format.
                Expanded(
                  flex: 7,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '"${verse.text}"',
                          textAlign: TextAlign.center,
                          // No maxLines/overflow — wraps across as many
                          // lines as it needs at full size rather than
                          // shrinking to fit.
                          style: AppTextStyles.serif(
                            fontSize: _isStories ? 52 : 48,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w600,
                            color: theme.textColor,
                            height: 1.4,
                          ).copyWith(shadows: textShadows),
                        ),
                        const SizedBox(height: 48),
                        Text(
                          verse.reference.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.sans(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: theme.referenceColor,
                            letterSpacing: 2,
                          ).copyWith(shadows: textShadows),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(width: 130, height: 1.5, color: theme.referenceColor.withValues(alpha: 0.7)),
                        const SizedBox(height: 14),
                        Text(
                          'Clama a Él',
                          // Bypasses AppTextStyles.serif's app-wide w700
                          // floor — this is a one-off brand mark on a
                          // shared image, not in-app body copy, so it can
                          // use the lighter weight as specified.
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: theme.textColor.withValues(alpha: 0.85),
                          ).copyWith(shadows: textShadows),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
