import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The AI's bubble while it works: a short label ("Thinking", "Reading the
/// book") followed by three dots that light up one after another.
///
/// With the phone's reduced-motion setting on, the dots do not move.
class ThinkingIndicator extends StatefulWidget {
  /// What is going on. A trailing "…" is dropped, because the dots replace it.
  final String label;

  const ThinkingIndicator({required this.label, super.key});

  @override
  State<ThinkingIndicator> createState() => _ThinkingIndicatorState();
}

class _ThinkingIndicatorState extends State<ThinkingIndicator>
    with SingleTickerProviderStateMixin {
  static const int _dotCount = 3;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  static final RegExp _trailingDots = RegExp(r'[….]+$');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// How bright dot [index] is, from 0.3 to 1. Each dot is a little behind the
  /// one before it, so the light runs along the row.
  double _opacity(int index) {
    final wave = math.sin(2 * math.pi * (_controller.value - index * 0.18));
    return 0.3 + 0.7 * ((wave + 1) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label.replaceFirst(_trailingDots, '').trimRight();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          liveRegion: true,
          label: label,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: dimen_14,
              vertical: dimen_12,
            ),
            decoration: BoxDecoration(
              color: surfaceWhite,
              borderRadius: BorderRadius.circular(dimen_18),
            ),
            child: reduceMotion
                ? Text('$label…', style: _style)
                : AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: _style),
                        for (var i = 0; i < _dotCount; i++)
                          Opacity(
                            opacity: _opacity(i),
                            child: Text('.', style: _style),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static final TextStyle _style = noteText.copyWith(
    height: 1.4,
    color: inkPrimary,
    fontWeight: FontWeight.w600,
  );
}
