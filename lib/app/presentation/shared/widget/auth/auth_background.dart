import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/system_ui.dart';

/// Misty page background used by every auth screen: the base tint with a mint
/// glow in the top-right corner and a blue glow in the top-left corner.
///
/// It is painted behind the status bar, which is made transparent with dark
/// icons so the bar blends into the background.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightScreenOverlay,
      child: CustomPaint(
        painter: const _AuthBackgroundPainter(),
        child: SizedBox.expand(child: child),
      ),
    );
  }
}

class _AuthBackgroundPainter extends CustomPainter {
  const _AuthBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = screenBackground);

    // Blue glow first so the mint glow sits on top, like the layered CSS.
    _glow(
      canvas,
      center: Offset.zero,
      radiusX: size.width * 0.9,
      radiusY: size.height * 0.5,
      color: authGlowBlue,
      fadeStop: 0.55,
    );
    _glow(
      canvas,
      center: Offset(size.width, 0),
      radiusX: size.width * 1.2,
      radiusY: size.height * 0.6,
      color: authGlowMint,
      fadeStop: 0.6,
    );
  }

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
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: [0, fadeStop],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radiusX));
    canvas.drawRect(
      Rect.fromCircle(center: Offset.zero, radius: radiusX),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AuthBackgroundPainter oldDelegate) => false;
}
