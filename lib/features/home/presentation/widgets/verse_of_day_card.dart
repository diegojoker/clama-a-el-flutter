import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/verse.dart';

/// Verse-of-the-day card with the "divine reveal" interaction, ported from
/// `src/components/VerseCard.tsx`. Before reveal: a pulsing gold orb invites
/// a tap ("Toca para recibir"). On tap: a flash + particle burst dissolves
/// into the revealed verse, whose lines fade in staggered.
///
/// The reference pulls a photographic background from Lovable's private
/// asset CDN (`verse-bg.jpg`), which isn't reachable outside that project —
/// replaced here with a brand-matched dark gradient.
class VerseOfDayCard extends StatefulWidget {
  final Verse verse;
  final String? moodEmoji;
  final String? moodLabel;
  final bool initiallyRevealed;
  final VoidCallback onRevealed;
  final VoidCallback? onInterpret;
  final VoidCallback? onShare;
  final VoidCallback? onWidget;
  final VoidCallback? onReadChapter;

  const VerseOfDayCard({
    super.key,
    required this.verse,
    required this.initiallyRevealed,
    required this.onRevealed,
    this.moodEmoji,
    this.moodLabel,
    this.onInterpret,
    this.onShare,
    this.onWidget,
    this.onReadChapter,
  });

  @override
  State<VerseOfDayCard> createState() => _VerseOfDayCardState();
}

class _VerseOfDayCardState extends State<VerseOfDayCard>
    with TickerProviderStateMixin {
  late bool _revealed;
  bool _animating = false;

  late final AnimationController _idleController;
  late final AnimationController _revealController;

  static const _particleCount = 8;
  static const _kBackgroundImageUrl = 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800';

  @override
  void initState() {
    super.initState();
    _revealed = widget.initiallyRevealed;
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (!_revealed) _idleController.repeat(reverse: true);

    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
  }

  @override
  void dispose() {
    _idleController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  void _handleReveal() {
    if (_revealed || _animating) return;
    setState(() => _animating = true);
    _idleController.stop();
    _revealController.forward(from: 0);

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _revealed = true);
      widget.onRevealed();
    });
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      setState(() => _animating = false);
    });
  }

  double _fade(double start, double end) {
    final v = _revealController.value;
    if (v <= start) return 0;
    if (v >= end) return 1;
    return (v - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: !_revealed ? _handleReveal : null,
      // A plain AspectRatio(4/5) forced a fixed height regardless of verse
      // length, overflowing when the revealed text ran long. The card now
      // keeps that same 4:5 look as a *minimum* height (LayoutBuilder derives
      // it from the available width) but grows past it when content needs
      // more room — Stack.alignment.center keeps short verses looking exactly
      // as before, since it only has visible effect when content is smaller
      // than the enforced minimum.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minHeight = constraints.maxWidth * 5 / 4;
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2C1810), AppColors.primary],
                ),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Falls back to the gradient decoration above when offline
                  // or if the photo fails to load — never shows a broken-image icon.
                  Positioned.fill(
                    child: Image.network(
                      _kBackgroundImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                    ),
                  ),
                  // Dark overlay whose opacity settles once revealed. Must be
                  // Positioned.fill — a childless Container otherwise tries to
                  // expand to fill its incoming constraints, which are
                  // unbounded now that the card's height isn't fixed.
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _revealController,
                      builder: (context, _) {
                        final opacity = _revealed
                            ? (_animating ? 0.75 - _fade(0.15, 0.5) * 0.35 : 0.4)
                            : 0.75;
                        return Container(color: Colors.black.withValues(alpha: opacity));
                      },
                    ),
                  ),
                  if (widget.moodEmoji != null && widget.moodLabel != null)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(widget.moodEmoji!, style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                            Text(
                              widget.moodLabel!,
                              style: AppTextStyles.sans(fontSize: 11, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (!_revealed) _buildIdleOrb(),
                  if (_animating) _buildParticles(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                    // Only the revealed verse needs to stay vertically
                    // centered as a block (matching the original fixed-height
                    // look for short verses, while still growing past the
                    // card's minimum height for long ones) — the idle hint
                    // stays top-anchored via its own top:96 padding, same as
                    // before.
                    child: _revealed ? Center(child: _buildRevealedContent()) : _buildIdleHint(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIdleOrb() {
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([_idleController, _revealController]),
        builder: (context, _) {
          final idleScale = 0.9 + _idleController.value * 0.2;
          final flashScale = _animating
              ? 1 + _fade(0.0, 0.23) * 19
              : 1.0;
          final scale = _animating ? flashScale : idleScale;
          final flashOpacity = _animating ? (1 - _fade(0.0, 0.23)).clamp(0.0, 1.0) : 1.0;
          return Opacity(
            opacity: _animating ? flashOpacity : 1.0,
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.85),
                      AppColors.accent.withValues(alpha: 0.0),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.5),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildParticles() {
    return Center(
      child: AnimatedBuilder(
        animation: _revealController,
        builder: (context, _) {
          final t = _fade(0.0, 0.46);
          final opacity = 1 - t;
          if (opacity <= 0) return const SizedBox.shrink();
          return Stack(
            alignment: Alignment.center,
            children: List.generate(_particleCount, (i) {
              final angle = (i / _particleCount) * 2 * math.pi;
              final dist = (90 + (i % 3) * 15) * t;
              final dx = math.cos(angle) * dist;
              final dy = math.sin(angle) * dist;
              return Transform.translate(
                offset: Offset(dx, dy),
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: 1 - t * 0.7,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accentGlow,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentGlow.withValues(alpha: 0.9),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildIdleHint() {
    return Padding(
      padding: const EdgeInsets.only(top: 96),
      child: Column(
        children: [
          Text(
            'Hay una palabra para ti hoy',
            textAlign: TextAlign.center,
            style: AppTextStyles.serif(fontSize: 17, color: Colors.white, height: 1.3),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _idleController,
            builder: (context, _) {
              final opacity = 0.4 + _idleController.value * 0.45;
              return Opacity(
                opacity: opacity,
                child: Text(
                  'Toca para recibir',
                  style: AppTextStyles.sans(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRevealedContent() {
    Widget line({required Widget child, required double start, required double end}) {
      if (!_animating) return child;
      return AnimatedBuilder(
        animation: _revealController,
        builder: (context, _) {
          final t = _fade(start, end);
          return Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: child),
          );
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        line(
          start: 0.46,
          end: 0.58,
          child: Text(
            'VERSÍCULO DEL DÍA',
            style: AppTextStyles.sans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.8),
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        line(
          start: 0.54,
          end: 0.68,
          child: Text(
            '"${widget.verse.text}"',
            textAlign: TextAlign.center,
            style: AppTextStyles.serif(
              fontSize: 24,
              fontStyle: FontStyle.italic,
              color: Colors.white,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 16),
        line(
          start: 0.65,
          end: 0.78,
          child: Text(
            widget.verse.reference.toUpperCase(),
            style: AppTextStyles.sans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
              letterSpacing: 1.5,
            ),
          ),
        ),
        if (widget.onReadChapter != null) ...[
          const SizedBox(height: 4),
          line(
            start: 0.68,
            end: 0.8,
            child: GestureDetector(
              onTap: widget.onReadChapter,
              child: Text(
                'Leer capítulo completo →',
                style: AppTextStyles.sans(fontSize: 11, color: AppColors.accent),
              ),
            ),
          ),
        ],
        if (widget.onInterpret != null || widget.onShare != null || widget.onWidget != null) ...[
          const SizedBox(height: 16),
          line(
            start: 0.78,
            end: 1.0,
            child: Column(
              children: [
                if (widget.onInterpret != null || widget.onShare != null)
                  Row(
                    children: [
                      if (widget.onInterpret != null)
                        Expanded(
                          child: _GhostButton(
                            icon: Icons.search,
                            label: 'Interpretar',
                            onTap: widget.onInterpret!,
                          ),
                        ),
                      if (widget.onInterpret != null && widget.onShare != null)
                        const SizedBox(width: 12),
                      if (widget.onShare != null)
                        Expanded(
                          child: _GhostButton(
                            icon: Icons.share,
                            label: 'Compartir',
                            onTap: widget.onShare!,
                          ),
                        ),
                    ],
                  ),
                if (widget.onWidget != null) ...[
                  const SizedBox(height: 8),
                  FractionallySizedBox(
                    widthFactor: 0.6,
                    child: _GhostButton(
                      icon: Icons.smartphone,
                      label: 'En mi pantalla',
                      onTap: widget.onWidget!,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _GhostButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GhostButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTextStyles.sans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
