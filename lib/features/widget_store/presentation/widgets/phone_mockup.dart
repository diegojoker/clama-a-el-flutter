import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../data/models/verse.dart';
import '../../models/widget_theme.dart';
import 'theme_background_renderer.dart';

/// `iphone_mockup.png`'s native pixel size — its aspect ratio drives the
/// outer frame so the photo is never stretched.
const _kImageWidth = 941.0;
const _kImageHeight = 1672.0;

/// Fractional bounds (relative to the mockup frame's own size, from
/// [LayoutBuilder]) of where the simulated widget sits over the phone
/// screen in the photo — approved visual spec (Lovable).
const _kWidgetLeftFrac = 0.20;
const _kWidgetTopFrac = 0.32;
const _kWidgetWidthFrac = 0.62;
const _kWidgetHeightFrac = 0.22;

const _kGold = Color(0xFFC9A84C);

/// Per-theme background + text styling for the simulated widget, matching
/// the design approved in Lovable. Kept local to this file rather than
/// [kWidgetThemes]'s `gradient`/`textColor` fields — those drive other
/// surfaces (Widget Store grid, share card) that weren't part of this spec.
class _MockupThemeStyle {
  final Color? solidColor;
  final List<Color>? gradientColors;
  final Color textColor;
  final bool hasGoldBorder;
  final bool isTransparent;

  const _MockupThemeStyle({
    this.solidColor,
    this.gradientColors,
    required this.textColor,
    this.hasGoldBorder = false,
    this.isTransparent = false,
  });
}

const _kMockupStyles = <String, _MockupThemeStyle>{
  'clasico': _MockupThemeStyle(solidColor: Color(0xFF1A3A5C), textColor: Colors.white),
  'cielo_nocturno': _MockupThemeStyle(solidColor: Color(0xFF0D1B2A), textColor: Colors.white),
  'amanecer': _MockupThemeStyle(
    gradientColors: [Color(0xFFC65102), Color(0xFFF9A825)],
    textColor: Colors.white,
  ),
  'acuarela': _MockupThemeStyle(solidColor: Color(0xFFE8D5B7), textColor: Color(0xFF2C1810)),
  'dorado_sagrado': _MockupThemeStyle(
    solidColor: Color(0xFF1A3A5C),
    textColor: Colors.white,
    hasGoldBorder: true,
  ),
  'minimalista': _MockupThemeStyle(solidColor: Colors.white, textColor: Colors.black),
  'transparente': _MockupThemeStyle(textColor: Colors.white, isTransparent: true),
  'jardin': _MockupThemeStyle(
    gradientColors: [Color(0xFF2D5A27), Color(0xFF7BC67E)],
    textColor: Colors.white,
  ),
  'amanecer_dorado': _MockupThemeStyle(
    gradientColors: [Color(0xFFC65102), Color(0xFFF9A825)],
    textColor: Colors.white,
  ),
  'mar_en_calma': _MockupThemeStyle(
    gradientColors: [Color(0xFF0D47A1), Color(0xFF4FC3F7)],
    textColor: Colors.white,
  ),
};

/// A real photo of an iPhone (screen visible, held in hand) with the
/// simulated widget for [theme] composited over the screen area — used by
/// [WidgetPreviewPage] to show what a theme actually looks like installed.
class PhoneMockup extends StatelessWidget {
  final WidgetTheme theme;
  final Verse verse;

  const PhoneMockup({super.key, required this.theme, required this.verse});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _kImageWidth / _kImageHeight,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 12)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                Positioned.fill(
                  child: Image.asset('assets/images/iphone_mockup.png', fit: BoxFit.cover),
                ),
                Positioned(
                  left: w * _kWidgetLeftFrac,
                  top: h * _kWidgetTopFrac,
                  width: w * _kWidgetWidthFrac,
                  height: h * _kWidgetHeightFrac,
                  child: _SimulatedWidget(theme: theme, verse: verse),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The simulated home-screen widget itself — background (theme color,
/// gradient, or photo) with a dark overlay, verse + reference centered, and
/// the brand logo anchored to the bottom-right corner.
class _SimulatedWidget extends StatelessWidget {
  final WidgetTheme theme;
  final Verse verse;

  const _SimulatedWidget({required this.theme, required this.verse});

  @override
  Widget build(BuildContext context) {
    final style = _kMockupStyles[theme.id] ?? _kMockupStyles['clasico']!;
    final textShadows = style.isTransparent ? kTransparentTextShadows : null;
    // The mockup uses its own Lovable-approved palette rather than
    // WidgetTheme.gradient (see _kMockupStyles' doc comment) — only
    // previewImageUrl is shared, since that's the one field every surface
    // must agree on to avoid the "shows a flat color instead of the photo"
    // bug this widget consolidates against.
    // Transparente (and any future style that's neither a gradient nor a
    // solid color — it's a checkerboard, not a fill) has both fields null;
    // falling through to a `!` here is what crashed the mockup.
    final fallbackColors = style.gradientColors ??
        (style.solidColor != null ? [style.solidColor!, style.solidColor!] : const [Colors.transparent, Colors.transparent]);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: style.hasGoldBorder ? Border.all(color: _kGold, width: 2) : null,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            // Unlike the Store grid/picker cards (flat color, no real
            // background), the mockup already has a real iPhone photo
            // underneath — Transparente here should let *that* show through,
            // same as it would show the user's actual wallpaper on a real
            // device, not a checkerboard.
            child: ThemeBackgroundRenderer(
              previewImageUrl: theme.previewImageUrl,
              gradientColors: fallbackColors,
              isTransparent: style.isTransparent,
              overlayColor: const Color(0x80000000),
            ),
          ),

          // Centered content — the Column fills the available height (no
          // outer Center + mainAxisSize.min, which would let overflow clip
          // asymmetrically), so MainAxisAlignment.center here gives equal
          // space above and below for the common case.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '"${verse.text}"',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.bold,
                    color: style.textColor,
                    height: 1.0,
                    letterSpacing: -0.3,
                  ).copyWith(shadows: textShadows),
                ),
                const SizedBox(height: 4),
                Text(
                  verse.reference.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _kGold,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ).copyWith(shadows: textShadows),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
