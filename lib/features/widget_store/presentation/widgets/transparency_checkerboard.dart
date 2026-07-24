import 'package:flutter/material.dart';

/// Standard "this is transparent" checkerboard, painted behind the
/// Transparente theme's grid card — a plain empty card would otherwise read
/// as broken rather than intentionally see-through.
class TransparencyCheckerboard extends StatelessWidget {
  final Widget child;

  const TransparencyCheckerboard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CheckerboardPainter(),
      child: child,
    );
  }
}

class _CheckerboardPainter extends CustomPainter {
  static const _squareSize = 10.0;
  static const _light = Color(0xFFE8E0D5);
  static const _dark = Color(0xFFCFC5B5);

  @override
  void paint(Canvas canvas, Size size) {
    final paintLight = Paint()..color = _light;
    final paintDark = Paint()..color = _dark;
    canvas.drawRect(Offset.zero & size, paintLight);
    for (double y = 0; y < size.height; y += _squareSize) {
      for (double x = 0; x < size.width; x += _squareSize) {
        final isDark = ((x / _squareSize).floor() + (y / _squareSize).floor()) % 2 == 0;
        if (isDark) {
          canvas.drawRect(Rect.fromLTWH(x, y, _squareSize, _squareSize), paintDark);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
