import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/app_logo/brain_book_painter.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// The app icon: the brain-over-book mark on a rounded gradient square.
///
/// An [animated] icon pops in (growing and straightening from a tilt), draws
/// its mark line by line, then floats gently up and down. With the phone's
/// "remove animations" setting on, it shows the finished mark and stands
/// still.
class AppIcon extends StatelessWidget {
  final double size;
  final double logoSize;

  /// Elapsed splash seconds. Null shows the finished, static mark.
  final double? seconds;

  final List<BoxShadow>? boxShadow;
  final Gradient? highlight;

  /// Whether the icon runs its own pop-in, draw-in and float animation.
  final bool animated;

  const AppIcon({
    required this.size,
    required this.logoSize,
    this.seconds,
    this.boxShadow,
    this.highlight,
    super.key,
  }) : animated = false;

  /// Icon used on the auth screens (58px with a 42px mark in the design). It
  /// animates itself.
  const AppIcon.small({super.key})
      : size = 58,
        logoSize = 42,
        seconds = null,
        boxShadow = null,
        highlight = null,
        animated = true;

  @override
  Widget build(BuildContext context) {
    if (!animated) return _buildIcon(seconds);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TimelineBuilder(
      builder: (context, t) {
        final pop = timelineProgress(
          t,
          delay: 0,
          duration: 0.9,
          curve: const Cubic(0.2, 0.9, 0.3, 1.25),
        );
        // After the pop, drift up and down by 3px, one cycle every 4.5 s.
        final bob = (reduceMotion || t < 1.2)
            ? 0.0
            : Curves.easeInOut.transform(_pingPong(((t - 1.2) % 4.5) / 4.5));
        return Opacity(
          opacity: pop.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -3 * bob),
            child: Transform.rotate(
              angle: lerpDouble(-14, 0, pop)! * math.pi / 180,
              child: Transform.scale(
                scale: lerpDouble(0.45, 1, pop)!,
                child: _buildIcon(reduceMotion ? null : t),
              ),
            ),
          ),
        );
      },
    );
  }

  static double _pingPong(double x) => x < 0.5 ? x * 2 : (1 - x) * 2;

  Widget _buildIcon(double? paintSeconds) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: brandShadowTint.withValues(alpha: 0.7),
                offset: const Offset(0, 10),
                blurRadius: 24,
                spreadRadius: -10,
              ),
            ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.3),
          gradient: highlight ??
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  fontColorWhite.withValues(alpha: 0.25),
                  fontColorWhite.withValues(alpha: 0),
                ],
                stops: const [0, 0.55],
              ),
        ),
        child: Center(
          child: CustomPaint(
            size: Size.square(logoSize),
            painter: BrainBookPainter(seconds: paintSeconds),
          ),
        ),
      ),
    );
  }
}
