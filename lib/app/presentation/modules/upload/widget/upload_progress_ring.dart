import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A ring that fills as the upload goes, with the book's cover inside it and
/// the percentage and current step underneath.
class UploadProgressRing extends StatelessWidget {
  /// From 0 to 1.
  final double progress;
  final int percent;
  final String stepLabel;
  final String bookTitle;
  final Color coverStart;
  final Color coverEnd;

  const UploadProgressRing({
    required this.progress,
    required this.percent,
    required this.stepLabel,
    required this.bookTitle,
    required this.coverStart,
    required this.coverEnd,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_10, bottom: dimen_6),
      child: Column(
        children: [
          SizedBox(
            width: 170,
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(170),
                  painter: _RingPainter(progress),
                ),
                // An open book whose pages keep turning under a scan line; the
                // book's own cover stands in until it has loaded.
                SizedBox(
                  width: 124,
                  height: 124,
                  child: AppLottie(
                    AppLottieAsset.book,
                    fallback: Center(
                      child: BookCover(
                        title: bookTitle,
                        colorStart: coverStart,
                        colorEnd: coverEnd,
                        width: 74,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: dimen_14),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$percent%', style: ringPercent),
                const WidgetSpan(child: SizedBox(width: dimen_6)),
                TextSpan(text: stepLabel, style: ringCaption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;

  const _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 74.0;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = ringTrack;
    canvas.drawCircle(center, radius, track);

    // The arc starts at the top and runs clockwise. The gradient runs from
    // the bottom-left to the top-right of the ring.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [ringStart, ringEnd],
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
