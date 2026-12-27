import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:inkleaf/app/presentation/styles/motion.dart';

/// The Lottie animations of the design, all under `assets/lottie/`.
///
/// [still] is the frame shown when the phone asks for no animation. [idle] is
/// the range a one-shot animation loops softly once it has finished (the
/// success tick breathes). [frameRate] caps how often the artwork is
/// redrawn: decorative loops use 30 to spare weak phones.
enum AppLottieAsset {
  success('success', loop: false, idle: (90, 150), still: 89),
  successNeutral('success_neutral', loop: false, idle: (90, 150), still: 89),
  plane('plane', loop: false, idle: (100, 150), still: 99),
  halo('halo', loop: true, still: 300, frameRate: 30),
  hero('hero', loop: true, still: 0, frameRate: 30),
  shelf('shelf', loop: true, still: 0, frameRate: 30),
  book('book', loop: true, still: 20, frameRate: 30),
  spark('spark', loop: true, still: 40, frameRate: 30),
  ripple('ripple', loop: true, still: 30, frameRate: 30),
  burst('burst', loop: false, still: 35);

  final String file;
  final bool loop;
  final (int, int)? idle;
  final int still;
  final double frameRate;

  const AppLottieAsset(
    this.file, {
    required this.loop,
    required this.still,
    this.idle,
    this.frameRate = 60,
  });

  String get path => 'assets/lottie/$file.json';
}

/// Plays one of the [AppLottieAsset]s. While the file loads, and if it ever
/// fails to load, [fallback] is shown instead (the plain Flutter drawing that
/// stood in this place before), so a screen never goes blank.
///
/// With "remove animations" on, the animation is not played: its still frame
/// is drawn once.
class AppLottie extends StatefulWidget {
  final AppLottieAsset asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  /// Called once when a non-looping animation reaches its last frame.
  final VoidCallback? onFinished;

  const AppLottie(
    this.asset, {
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.fallback,
    this.onFinished,
    super.key,
  });

  @override
  State<AppLottie> createState() => _AppLottieState();
}

class _AppLottieState extends State<AppLottie>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  LottieComposition? _composition;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = reduceMotionOf(context);
    if (reduced != _reduced) {
      _reduced = reduced;
      _apply();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onLoaded(LottieComposition composition) {
    _composition = composition;
    _controller.duration = composition.duration;
    _apply();
  }

  void _apply() {
    final composition = _composition;
    if (composition == null) return;
    final frames = composition.durationFrames;
    _controller.stop();
    if (_reduced) {
      _controller.value = (widget.asset.still / frames).clamp(0.0, 1.0);
      return;
    }
    _controller.value = 0;
    if (widget.asset.loop) {
      _controller.repeat();
      return;
    }
    _controller.forward().whenComplete(() {
      if (!mounted) return;
      widget.onFinished?.call();
      final idle = widget.asset.idle;
      if (idle == null) return;
      _controller.repeat(
        min: idle.$1 / frames,
        max: idle.$2 / frames,
        period: composition.duration * ((idle.$2 - idle.$1) / frames),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.fallback ??
        SizedBox(width: widget.width, height: widget.height);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Lottie.asset(
            widget.asset.path,
            controller: _controller,
            onLoaded: _onLoaded,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            frameRate: FrameRate(widget.asset.frameRate),
            frameBuilder: (context, child, composition) =>
                composition == null ? fallback : child,
            errorBuilder: (context, error, stackTrace) => fallback,
          ),
        ),
      ),
    );
  }
}
