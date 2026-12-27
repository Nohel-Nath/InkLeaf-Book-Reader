import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// Thin loading bar at the bottom of the splash that fades in and then fills.
class SplashProgressBar extends StatelessWidget {
  final double seconds;

  const SplashProgressBar({required this.seconds, super.key});

  static const double _width = 120;
  static const double _height = 4;

  @override
  Widget build(BuildContext context) {
    final visible = timelineProgress(seconds, delay: 1.6, duration: 0.4);
    final fill = timelineProgress(
      seconds,
      delay: 1.7,
      duration: 1.6,
      curve: Curves.ease,
    );
    return Opacity(
      opacity: visible,
      child: Container(
        width: _width,
        height: _height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: fontColorWhite.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: _width * fill,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [brandGradientStart, brandGradientEnd],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
