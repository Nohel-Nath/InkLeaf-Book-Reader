import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/motion.dart';

/// Fades [child] in while it rises 16px, once, when it first appears. Items
/// of one screen use increasing [index] so they arrive one after another,
/// 42 ms apart (capped at 14 steps).
///
/// Use it on the fixed parts of a screen, not on rows built lazily inside a
/// scrolling list, which would replay as they scroll back into view. With
/// "remove animations" on, the child is shown at once.
class RiseIn extends StatefulWidget {
  final Widget child;
  final int index;

  /// Extra wait before the entrance starts, on top of the 90 ms base.
  final Duration delay;
  final double distance;

  /// How visible the child is on the very first frame, from 0 (invisible) to
  /// 1. A screen that slides in uses a value above 0, so it is never blank
  /// while it arrives.
  final double startOpacity;

  /// Starts at once, without the 90 ms base wait.
  final bool immediate;

  const RiseIn({
    required this.child,
    this.index = 0,
    this.delay = Duration.zero,
    this.distance = 16,
    this.startOpacity = 0,
    this.immediate = false,
    super.key,
  });

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final Duration _wait = (widget.immediate
          ? Duration.zero
          : const Duration(milliseconds: 90)) +
      entranceStep * widget.index.clamp(0, 14) +
      widget.delay;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _wait + entranceDuration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _wait.inMilliseconds / (_wait + entranceDuration).inMilliseconds,
      1,
      curve: easeOutSoft,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        // The wrappers stay after the animation ends (at full opacity and no
        // offset they paint nothing extra). Removing them would move the child
        // in the tree and rebuild the whole screen, losing what it had loaded.
        return Opacity(
          opacity: widget.startOpacity + (1 - widget.startOpacity) * t,
          child: Transform.translate(
            offset: Offset(0, widget.distance * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
