import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// Draws the InkLeaf mark: a neural-network brain with an orbit ring
/// above an open book, in white strokes on a 100x100 grid.
///
/// With [seconds] set, the mark draws itself on the splash timeline (pages and
/// network lines sketch in, nodes fade and then twinkle, the orbit appears).
/// With [seconds] null it renders the finished mark.
class BrainBookPainter extends CustomPainter {
  final double? seconds;

  const BrainBookPainter({this.seconds});

  static const List<Offset> _nodes = [
    Offset(50, 14),
    Offset(37, 19),
    Offset(63, 19),
    Offset(28, 29),
    Offset(43, 26),
    Offset(57, 27),
    Offset(72, 29),
    Offset(31, 41),
    Offset(46, 38),
    Offset(60, 39),
    Offset(70, 42),
    Offset(40, 50),
    Offset(54, 50),
    Offset(64, 50),
  ];

  static const List<List<int>> _edges = [
    [0, 1], [0, 2], [1, 4], [2, 5], [1, 3], [2, 6], [4, 5], [3, 7], //
    [4, 8], [5, 9], [6, 10], [3, 4], [5, 6], [7, 8], [8, 9], [9, 10],
    [7, 11], [8, 11], [8, 12], [9, 12], [9, 13], [10, 13], [11, 12],
    [12, 13], [0, 4], [0, 5],
  ];

  static final List<Path> _pages = [
    Path()
      ..moveTo(50, 69)
      ..quadraticBezierTo(31, 59, 12, 63),
    Path()
      ..moveTo(50, 74)
      ..quadraticBezierTo(31, 64, 12, 68),
    Path()
      ..moveTo(50, 79)
      ..quadraticBezierTo(31, 70, 12, 74),
    Path()
      ..moveTo(50, 69)
      ..quadraticBezierTo(69, 59, 88, 63),
    Path()
      ..moveTo(50, 74)
      ..quadraticBezierTo(69, 64, 88, 68),
    Path()
      ..moveTo(50, 79)
      ..quadraticBezierTo(69, 70, 88, 74),
    Path()
      ..moveTo(50, 66)
      ..lineTo(50, 82),
    Path()
      ..moveTo(12, 63)
      ..lineTo(12, 74),
    Path()
      ..moveTo(88, 63)
      ..lineTo(88, 74),
  ];

  static const double _orbitTilt = -18 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    // Soft glow pass underneath, then the crisp strokes on top.
    _paintScene(canvas, glow: true);
    _paintScene(canvas, glow: false);
  }

  void _paintScene(Canvas canvas, {required bool glow}) {
    final time = seconds;
    final animated = time != null;
    final t = time ?? 0;

    Paint stroke(double width, double opacity) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = fontColorWhite.withValues(alpha: opacity);
      if (glow) paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4);
      return paint;
    }

    Paint fill(double opacity) {
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = fontColorWhite.withValues(alpha: opacity);
      if (glow) paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4);
      return paint;
    }

    // Orbit ring and the dot travelling along it.
    final orbit = animated
        ? timelineProgress(t, delay: 1.2, duration: 0.6, curve: Curves.ease)
        : 1.0;
    if (orbit > 0) {
      canvas.save();
      canvas.translate(50, 33);
      canvas.rotate(_orbitTilt);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 66, height: 18),
        stroke(1.3, 0.7 * orbit),
      );
      final angle = math.pi + 2 * math.pi * ((t % 5) / 5);
      canvas.drawCircle(
        Offset(33 * math.cos(angle), 9 * math.sin(angle)),
        2,
        fill(orbit),
      );
      canvas.restore();
    }

    // Network edges.
    final edgePaint = stroke(1.1, 0.95);
    for (var i = 0; i < _edges.length; i++) {
      final a = _nodes[_edges[i][0]];
      final b = _nodes[_edges[i][1]];
      if (!animated) {
        canvas.drawLine(a, b, edgePaint);
        continue;
      }
      final p = timelineProgress(
        t,
        delay: 0.55 + i * 0.035,
        duration: 0.9,
        curve: Curves.ease,
      );
      final length = (b - a).distance;
      final reveal = math.min(length, 30 * p);
      if (reveal > 0.01) {
        canvas.drawLine(a, Offset.lerp(a, b, reveal / length)!, edgePaint);
      }
    }

    // Network nodes.
    for (var i = 0; i < _nodes.length; i++) {
      var opacity = 1.0;
      if (animated) {
        opacity = timelineProgress(t, delay: 0.9 + i * 0.06, duration: 0.4);
        final twinkleStart = 1.8 + i * 0.17;
        if (t >= twinkleStart) {
          final u = ((t - twinkleStart) % 2.4) / 2.4;
          opacity =
              u < 0.5 ? 1 - 0.55 * (u / 0.5) : 0.45 + 0.55 * ((u - 0.5) / 0.5);
        }
      }
      if (opacity > 0) {
        canvas.drawCircle(_nodes[i], 2.3, fill(opacity * 0.95));
      }
    }

    // Open book pages.
    final pagePaint = stroke(2.6, 1);
    for (var i = 0; i < _pages.length; i++) {
      if (!animated) {
        canvas.drawPath(_pages[i], pagePaint);
        continue;
      }
      final p = timelineProgress(
        t,
        delay: 0.35 + i * 0.08,
        duration: 1,
        curve: Curves.ease,
      );
      if (p <= 0) continue;
      for (final PathMetric metric in _pages[i].computeMetrics()) {
        final reveal = math.min(metric.length, 60 * p);
        canvas.drawPath(metric.extractPath(0, reveal), pagePaint);
      }
    }
  }

  @override
  bool shouldRepaint(BrainBookPainter oldDelegate) {
    return oldDelegate.seconds != seconds;
  }
}
