import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// The page background of every signed-in screen: the base tint with a soft
/// teal glow in the top-right corner and a soft indigo glow in the top-left
/// corner. It is opaque and painted once, so a screen sliding in never shows
/// the one below, and the screens on top use a transparent Scaffold.
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _AppBackgroundPainter(),
      child: child,
    );
  }
}

class _AppBackgroundPainter extends CustomPainter {
  const _AppBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = screenBackground);
    // Indigo first, so the teal glow sits on top of it.
    _glow(
      canvas,
      center: Offset(-size.width * 0.12, -size.height * 0.02),
      radiusX: size.width * 0.95,
      radiusY: size.height * 0.42,
      color: screenGlowIndigo,
      fadeStop: 0.58,
    );
    _glow(
      canvas,
      center: Offset(size.width * 1.08, -size.height * 0.06),
      radiusX: size.width * 1.3,
      radiusY: size.height * 0.48,
      color: screenGlowTeal,
      fadeStop: 0.6,
    );
  }

  /// A soft elliptical glow: [color] at [center] fading to nothing at
  /// [fadeStop] of the way to the edge of the ellipse.
  void _glow(
    Canvas canvas, {
    required Offset center,
    required double radiusX,
    required double radiusY,
    required Color color,
    required double fadeStop,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    // Squash a circular gradient into an ellipse.
    canvas.scale(1, radiusY / radiusX);
    final rect = Rect.fromCircle(center: Offset.zero, radius: radiusX);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: [0, fadeStop],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AppBackgroundPainter oldDelegate) => false;
}
