import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';

/// Fades [child] in while sliding it up 12px, on the timeline clock
/// ([seconds] comes from a [TimelineBuilder]).
class FadeUp extends StatelessWidget {
  final double seconds;
  final double delay;
  final double duration;
  final Widget child;

  const FadeUp({
    required this.seconds,
    required this.delay,
    required this.child,
    this.duration = 0.6,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = timelineProgress(
      seconds,
      delay: delay,
      duration: duration,
      curve: Curves.ease,
    );
    return Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
    );
  }
}
