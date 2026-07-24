import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/theme/app_text_styles.dart';

/// Short, varied phrases shown on [RestMomentPage] — picked at random each
/// time, never the same wording twice in a row by feel.
const kRestMomentPhrases = [
  'Que esta Palabra te acompañe hoy',
  'Lleva esta paz contigo',
  'Dios está contigo en cada paso',
  'Un momento de quietud antes de seguir',
  'Que la calma te acompañe',
  'Gracias por abrir tu corazón hoy',
];

/// A brief (2.5s), wordless-except-one-line pause shown after a long Hablar
/// conversation, before returning to Home — a soft watercolor wash and one
/// short phrase, then it dismisses itself and calls [onDone] (used to check
/// interstitial eligibility only *after* this beat, never immediately on
/// leaving the conversation).
class RestMomentPage extends StatefulWidget {
  final VoidCallback? onDone;

  const RestMomentPage({super.key, this.onDone});

  @override
  State<RestMomentPage> createState() => _RestMomentPageState();
}

class _RestMomentPageState extends State<RestMomentPage> {
  late final String _phrase;

  @override
  void initState() {
    super.initState();
    _phrase = kRestMomentPhrases[Random().nextInt(kRestMomentPhrases.length)];
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onDone?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8D5B7), Color(0xFFC9A84C), Color(0xFF1A3A5C)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Soft blurred washes over the gradient, evoking watercolor
            // rather than a flat/sharp-edged fill.
            Positioned(
              top: -60,
              left: -40,
              child: _wash(220, Colors.white.withValues(alpha: 0.18)),
            ),
            Positioned(
              bottom: -80,
              right: -50,
              child: _wash(260, const Color(0xFF1A3A5C).withValues(alpha: 0.22)),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Text(
                  _phrase,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.serif(
                    fontSize: 22,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    height: 1.4,
                  ).copyWith(
                    shadows: const [Shadow(color: Color.fromRGBO(0, 0, 0, 0.35), blurRadius: 12, offset: Offset(0, 2))],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wash(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
