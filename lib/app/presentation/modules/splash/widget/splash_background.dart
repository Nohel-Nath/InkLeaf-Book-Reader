import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/system_ui.dart';

/// Slate-to-mist vertical gradient with a soft light bloom behind the logo.
///
/// The top of the gradient is dark slate, so the status bar above it is made
/// transparent with light icons.
class SplashBackground extends StatelessWidget {
  const SplashBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkScreenOverlay,
      child: SizedBox.expand(
        child: CustomPaint(painter: _SplashBackgroundPainter()),
      ),
    );
  }
}

class _SplashBackgroundPainter extends CustomPainter {
  const _SplashBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [splashTop, splashMiddle, splashBottom],
          stops: [0, 0.52, 1],
        ).createShader(rect),
    );

    // Ellipse centred at 50% / 38%, 90% wide and 55% tall, fading by 70%.
    final radiusX = size.width * 0.9;
    final radiusY = size.height * 0.55;
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.38);
    canvas.scale(1, radiusY / radiusX);
    final glowRect = Rect.fromCircle(center: Offset.zero, radius: radiusX);
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            splashGlow.withValues(alpha: 0.55),
            splashGlow.withValues(alpha: 0),
          ],
          stops: const [0, 0.7],
        ).createShader(glowRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashBackgroundPainter oldDelegate) => false;
}
