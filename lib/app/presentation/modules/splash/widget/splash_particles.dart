import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// Tiny glowing dots that drift upward and fade, scattered behind the logo.
class SplashParticles extends StatelessWidget {
  final double seconds;

  const SplashParticles({required this.seconds, super.key});

  // left %, top %, size px, delay s, duration s
  static const List<List<double>> _particles = [
    [12, 18, 4, 0, 5],
    [78, 12, 3, 1.2, 6],
    [88, 40, 5, 2.1, 5.5],
    [20, 62, 3, 0.6, 6.5],
    [64, 72, 4, 1.8, 5],
    [40, 30, 2, 3, 6],
    [8, 84, 4, 2.6, 5.8],
    [92, 78, 3, 0.9, 6.2],
    [54, 10, 3, 3.6, 5.4],
    [30, 88, 2, 1.5, 6.8],
    [70, 54, 2, 4.2, 5.6],
    [46, 92, 4, 0.3, 6],
    [84, 24, 2, 2.9, 6.4],
    [16, 40, 3, 4.6, 5.2],
    [60, 26, 2, 1, 7],
    [26, 10, 3, 3.3, 6.1],
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              for (final p in _particles)
                _buildParticle(constraints.biggest, p),
            ],
          );
        },
      ),
    );
  }

  Widget _buildParticle(Size area, List<double> p) {
    final left = area.width * p[0] / 100;
    final top = area.height * p[1] / 100;
    final size = p[2];
    final delay = p[3];
    final duration = p[4];

    if (seconds < delay) return const SizedBox.shrink();
    final u = ((seconds - delay) % duration) / duration;
    const peak = 0.35;
    final opacity = u < peak
        ? 0.95 * Curves.easeInOut.transform(u / peak)
        : 0.95 * (1 - Curves.easeInOut.transform((u - peak) / (1 - peak)));
    final move = Curves.easeInOut.transform(u);

    return Positioned(
      left: left,
      top: top,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, -46 * move),
          child: Transform.scale(
            scale: 0.5 + 0.5 * move,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fontColorWhite,
                boxShadow: [
                  BoxShadow(
                    color: fontColorWhite.withValues(alpha: 0.75),
                    blurRadius: 10,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
