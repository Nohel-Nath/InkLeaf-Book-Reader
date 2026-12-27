import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// Thin rounded bar showing how far along something is, filled with the
/// brand gradient.
class ProgressBar extends StatelessWidget {
  /// From 0 to 1.
  final double value;
  final double height;

  const ProgressBar({required this.value, this.height = 6, super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: progressTrack,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: brandCardGradient,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
