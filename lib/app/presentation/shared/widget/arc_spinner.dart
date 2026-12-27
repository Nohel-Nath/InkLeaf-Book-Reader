import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';

/// A circle outline with one quarter picked out in another colour, turning
/// once a second.
class ArcSpinner extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Color arcColor;

  const ArcSpinner({
    required this.size,
    required this.strokeWidth,
    required this.trackColor,
    required this.arcColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return TimelineBuilder(
      builder: (context, seconds) {
        return CustomPaint(
          size: Size.square(size),
          painter: _ArcSpinnerPainter(
            turn: seconds % 1,
            strokeWidth: strokeWidth,
            trackColor: trackColor,
            arcColor: arcColor,
          ),
        );
      },
    );
  }
}

class _ArcSpinnerPainter extends CustomPainter {
  final double turn;
  final double strokeWidth;
  final Color trackColor;
  final Color arcColor;

  const _ArcSpinnerPainter({
    required this.turn,
    required this.strokeWidth,
    required this.trackColor,
    required this.arcColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Rect.fromLTWH(0, 0, size.width, size.height).deflate(strokeWidth / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawOval(rect, paint);

    paint.color = arcColor;
    canvas.drawArc(
      rect,
      -math.pi / 2 + turn * 2 * math.pi,
      math.pi / 2,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArcSpinnerPainter oldDelegate) {
    return oldDelegate.turn != turn ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.arcColor != arcColor;
  }
}
