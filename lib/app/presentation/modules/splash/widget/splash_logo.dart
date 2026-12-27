import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/app_logo/app_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// The big app icon on the splash: it pops in, then bobs gently inside a
/// pulsing mint halo while the mark draws itself.
class SplashLogo extends StatelessWidget {
  final double seconds;

  const SplashLogo({required this.seconds, super.key});

  static const double _wrapSize = 160;
  static const double _iconSize = 150;
  static const double _logoSize = 118;
  static const double _haloInset = 34;
  static const double _lottieInset = 82;

  @override
  Widget build(BuildContext context) {
    final pop = timelineProgress(
      seconds,
      delay: 0,
      duration: 0.9,
      curve: const Cubic(0.2, 0.9, 0.3, 1.25),
    );
    final bob = seconds < 1.2
        ? 0.0
        : Curves.easeInOut.transform(_pingPong(((seconds - 1.2) % 4.5) / 4.5));
    final angle = lerpDouble(-14, -6, pop)! * math.pi / 180;

    return SizedBox(
      width: _wrapSize,
      height: _wrapSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          _buildHalo(),
          // Slow light rays, orbiting sparks and twinkles around the logo.
          const Positioned(
            left: -_lottieInset,
            top: -_lottieInset,
            right: -_lottieInset,
            bottom: -_lottieInset,
            child: AppLottie(AppLottieAsset.halo),
          ),
          Opacity(
            opacity: pop.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, -9 * bob),
              child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                  scale: lerpDouble(0.45, 1, pop)!,
                  child: AppIcon(
                    size: _iconSize,
                    logoSize: _logoSize,
                    seconds: seconds,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF081C32).withValues(alpha: 0.75),
                        offset: const Offset(0, 34),
                        blurRadius: 50,
                        spreadRadius: -22,
                      ),
                    ],
                    highlight: LinearGradient(
                      begin: const Alignment(-0.342, -0.94),
                      end: const Alignment(0.342, 0.94),
                      colors: [
                        fontColorWhite.withValues(alpha: 0.28),
                        fontColorWhite.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.45],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHalo() {
    var opacity = timelineProgress(
      seconds,
      delay: 0.3,
      duration: 0.8,
      curve: Curves.ease,
    );
    var scale = 1.0;
    if (seconds >= 1.1) {
      final pulse = Curves.easeInOut.transform(
        _pingPong(((seconds - 1.1) % 3) / 3),
      );
      opacity = 1 - 0.45 * pulse;
      scale = 1 + 0.14 * pulse;
    }
    const size = _wrapSize + _haloInset * 2;
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                splashHalo.withValues(alpha: 0.55),
                splashHalo.withValues(alpha: 0),
              ],
              stops: const [0, 0.62],
            ),
          ),
        ),
      ),
    );
  }

  /// 0 to 1 over the first half of a cycle and back to 0 over the second.
  double _pingPong(double u) => u < 0.5 ? u * 2 : (1 - u) * 2;
}
