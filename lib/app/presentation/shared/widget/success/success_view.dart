import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_background.dart';
import 'package:inkleaf/app/presentation/shared/widget/fade_up.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/countdown_ring.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Full-screen confirmation: a gradient badge with an animated tick and
/// ripple rings, a title and a short message. Once the text has faded in, a
/// ring counts down [countdown] and then [onCountdownComplete] is called.
class SuccessView extends StatefulWidget {
  final String title;
  final String message;
  final String redirectDestination;
  final VoidCallback onCountdownComplete;
  final Duration countdown;

  /// Greys the badge and rings, for a goodbye screen such as a deleted account.
  final bool isNeutral;

  /// A different celebration than the default one, such as the paper plane
  /// for 'Sent for review'.
  final AppLottieAsset? animation;

  const SuccessView({
    required this.title,
    required this.message,
    required this.redirectDestination,
    required this.onCountdownComplete,
    this.countdown = const Duration(seconds: 5),
    this.isNeutral = false,
    this.animation,
    super.key,
  });

  @override
  State<SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<SuccessView> {
  static const double _badgeSize = 136;
  static const double _coreSize = 100;
  static const double _lottieSize = 200;

  /// Seconds into the screen when the countdown block fades in and starts.
  static const double _countdownStart = 0.9;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final total = Duration(
      milliseconds:
          (_countdownStart * 1000).round() + widget.countdown.inMilliseconds,
    );
    _timer = Timer(total, () {
      if (mounted) widget.onCountdownComplete();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final countdownSeconds = widget.countdown.inMilliseconds / 1000;
    return Scaffold(
      backgroundColor: screenBackground,
      body: AuthBackground(
        child: SafeArea(
          child: TimelineBuilder(
            builder: (context, seconds) {
              return Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLottieBadge(seconds, reduceMotion),
                            const SizedBox(height: dimen_30),
                            FadeUp(
                              seconds: seconds,
                              delay: 0.5,
                              child: Text(
                                widget.title,
                                textAlign: TextAlign.center,
                                style: authTitle,
                              ),
                            ),
                            const SizedBox(height: dimen_8),
                            FadeUp(
                              seconds: seconds,
                              delay: 0.65,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 290),
                                child: Text(
                                  widget.message,
                                  textAlign: TextAlign.center,
                                  style: authLead,
                                ),
                              ),
                            ),
                            const SizedBox(height: 40),
                            FadeUp(
                              seconds: seconds,
                              delay: _countdownStart,
                              child: _buildCountdown(seconds, countdownSeconds),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCountdown(double seconds, double countdownSeconds) {
    final elapsed = (seconds - _countdownStart).clamp(0.0, countdownSeconds);
    final left = countdownSeconds - elapsed;
    return CountdownRing(
      remaining: left / countdownSeconds,
      secondsLeft: math.max(1, left.ceil()),
      destination: widget.redirectDestination,
    );
  }

  /// The Lottie celebration: the ball pops, the tick draws itself, confetti
  /// and sparks fly (none for the grey goodbye variant), then it breathes. The
  /// hand-drawn badge below is what shows until it has loaded.
  Widget _buildLottieBadge(double seconds, bool reduceMotion) {
    return SizedBox(
      width: _lottieSize,
      height: _lottieSize - 52,
      child: OverflowBox(
        maxWidth: _lottieSize,
        maxHeight: _lottieSize,
        child: AppLottie(
          widget.isNeutral
              ? AppLottieAsset.successNeutral
              : (widget.animation ?? AppLottieAsset.success),
          width: _lottieSize,
          height: _lottieSize,
          fallback: Center(
            child: _buildBadge(seconds, showRings: !reduceMotion),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(double seconds, {required bool showRings}) {
    final pop = timelineProgress(
      seconds,
      delay: 0,
      duration: 0.6,
      curve: const Cubic(0.2, 0.9, 0.3, 1.3),
    );
    final check = timelineProgress(
      seconds,
      delay: 0.45,
      duration: 0.5,
      curve: Curves.ease,
    );

    return SizedBox(
      width: _badgeSize,
      height: _badgeSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showRings) ...[
            _ring(seconds, delay: 0.6),
            _ring(seconds, delay: 1.4),
          ],
          Opacity(
            opacity: pop.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: lerpDouble(0.3, 1, pop)!,
              child: Container(
                width: _coreSize,
                height: _coreSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: const Alignment(-0.574, -0.819),
                    end: const Alignment(0.574, 0.819),
                    colors: widget.isNeutral
                        ? [
                            neutralGradientStart,
                            neutralGradientMiddle,
                            neutralGradientEnd,
                          ]
                        : [
                            brandGradientStart,
                            brandGradientMiddle,
                            brandGradientEnd,
                          ],
                    stops: const [0, 0.5, 1],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF143C5A).withValues(alpha: 0.6),
                      offset: const Offset(0, 22),
                      blurRadius: 36,
                      spreadRadius: -14,
                    ),
                  ],
                ),
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(58),
                    painter: _TickPainter(check),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double seconds, {required double delay}) {
    if (seconds < delay) return const SizedBox.shrink();
    const period = 2.4;
    final phase = ((seconds - delay) % period) / period;
    final eased = Curves.easeOut.transform(phase);
    return Opacity(
      opacity: lerpDouble(0.85, 0, eased)!,
      child: Transform.scale(
        scale: lerpDouble(0.72, 1.4, eased)!,
        child: Container(
          width: _badgeSize,
          height: _badgeSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: (widget.isNeutral ? neutralGradientMiddle : brandAccent)
                  .withValues(alpha: 0.55),
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

/// White tick that draws itself as [progress] goes from 0 to 1.
class _TickPainter extends CustomPainter {
  final double progress;

  const _TickPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    // The tick is authored on a 52x52 grid.
    canvas.scale(size.width / 52);
    final path = Path()
      ..moveTo(14, 27)
      ..lineTo(22, 35)
      ..lineTo(38, 18);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = fontColorWhite;
    for (final PathMetric metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, math.min(metric.length, 40 * progress)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
