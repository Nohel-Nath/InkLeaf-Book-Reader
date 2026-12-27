import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Drives a time-based animation by exposing the elapsed seconds since the
/// widget was mounted. Lets a screen describe delayed, staggered and endlessly
/// looping animations (like the CSS timeline in the design) from one clock.
///
/// When the platform asks for reduced motion, [builder] is called once with
/// [reducedMotionSeconds] and the ticker never starts.
class TimelineBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, double seconds) builder;
  final double reducedMotionSeconds;

  const TimelineBuilder({
    required this.builder,
    this.reducedMotionSeconds = 60,
    super.key,
  });

  @override
  State<TimelineBuilder> createState() => _TimelineBuilderState();
}

class _TimelineBuilderState extends State<TimelineBuilder>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _seconds.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
      _seconds.value = widget.reducedMotionSeconds;
      _started = false;
    } else if (!_started) {
      _started = true;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _seconds,
      builder: (context, seconds, _) => widget.builder(context, seconds),
    );
  }
}

/// Progress (0 to 1) of an animation that starts at [delay] seconds and lasts
/// [duration] seconds, shaped by [curve].
double timelineProgress(
  double seconds, {
  required double delay,
  required double duration,
  Curve curve = Curves.linear,
}) {
  final t = ((seconds - delay) / duration).clamp(0.0, 1.0);
  return curve.transform(t);
}
