import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// A recording drawn as bars, loudest where the voice was loudest. The part
/// already played is in the brand colour. Tapping or dragging on it picks a
/// moment: [onSeek] gets that moment as a fraction from 0 to 1.
class WaveformBar extends StatelessWidget {
  /// Loudness levels from 0 to 100, one per bar.
  final List<int> levels;

  /// How much has been played, from 0 to 1.
  final double progress;
  final double height;
  final ValueChanged<double>? onSeek;

  /// Called when the finger lets go after dragging.
  final ValueChanged<double>? onSeekEnd;

  const WaveformBar({
    required this.levels,
    required this.progress,
    this.height = 30,
    this.onSeek,
    this.onSeekEnd,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double fractionAt(double dx) =>
            width <= 0 ? 0 : (dx / width).clamp(0.0, 1.0).toDouble();
        final seek = onSeek;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: seek == null
              ? null
              : (d) {
                  final fraction = fractionAt(d.localPosition.dx);
                  seek(fraction);
                  onSeekEnd?.call(fraction);
                },
          onHorizontalDragStart:
              seek == null ? null : (d) => seek(fractionAt(d.localPosition.dx)),
          onHorizontalDragUpdate:
              seek == null ? null : (d) => seek(fractionAt(d.localPosition.dx)),
          onHorizontalDragEnd: onSeekEnd == null || seek == null
              ? null
              : (_) => onSeekEnd!(progress),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _WaveformPainter(
                levels: levels,
                progress: progress.clamp(0.0, 1.0).toDouble(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  /// Used when a note has no levels, so a bar of some kind is still drawn.
  static const List<int> _flat = [30, 30, 30, 30, 30, 30, 30, 30];

  final List<int> levels;
  final double progress;

  const _WaveformPainter({required this.levels, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final bars = levels.isEmpty ? _flat : levels;
    final slot = size.width / bars.length;
    final barWidth = (slot * 0.62).clamp(2.0, 5.0).toDouble();
    final played = Paint()..color = brandPrimary;
    final rest = Paint()..color = waveformRest;
    final middle = size.height / 2;
    for (var i = 0; i < bars.length; i++) {
      // Quiet bars keep a little height so the line never disappears.
      final level = bars[i].clamp(0, 100) / 100;
      final barHeight = 4 + level * (size.height - 4);
      final x = slot * i + (slot - barWidth) / 2;
      final center = (slot * i + slot / 2) / size.width;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, middle - barHeight / 2, barWidth, barHeight),
          Radius.circular(barWidth / 2),
        ),
        center <= progress ? played : rest,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.levels != levels;
  }
}
