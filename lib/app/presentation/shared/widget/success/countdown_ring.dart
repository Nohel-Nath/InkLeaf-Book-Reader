import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Round countdown: a gradient ring that drains smoothly while the whole
/// seconds left are shown in the middle, with a "Redirecting to ..." line
/// underneath.
///
/// [remaining] is the fraction of the countdown still left, from 1 down to 0.
class CountdownRing extends StatelessWidget {
  final double remaining;
  final int secondsLeft;
  final String destination;

  const CountdownRing({
    required this.remaining,
    required this.secondsLeft,
    required this.destination,
    super.key,
  });

  static const double _size = 66;
  static const double _strokeWidth = 4;

  @override
  Widget build(BuildContext context) {
    final unit = secondsLeft == 1 ? 'second' : 'seconds';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: _size,
          height: _size,
          child: CustomPaint(
            painter: _RingPainter(remaining, _strokeWidth),
            child: Center(child: Text('$secondsLeft', style: countdownNumber)),
          ),
        ),
        const SizedBox(height: dimen_14),
        Text(
          'Redirecting to $destination in $secondsLeft $unit...',
          textAlign: TextAlign.center,
          style: fieldHint,
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double remaining;
  final double strokeWidth;

  const _RingPainter(this.remaining, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);

    canvas.drawArc(
      arcRect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = inkTertiary.withValues(alpha: 0.35),
    );

    if (remaining <= 0) return;
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * remaining,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          // Ends back on the start colour so the round cap at 12 o'clock,
          // which samples just before angle 0, doesn't pick up the dark end.
          colors: [
            brandGradientStart,
            brandGradientMiddle,
            brandGradientEnd,
            brandGradientStart,
          ],
          stops: [0, 0.4, 0.85, 1],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.remaining != remaining;
  }
}
