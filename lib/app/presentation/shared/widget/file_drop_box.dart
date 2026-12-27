import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The file in a dashed box: a PDF badge, the file name and a hint under it,
/// and a Change button. With no [name] yet it invites the reader to choose
/// one, and with an [errorText] the dashes turn red and the message shows
/// underneath.
class FileDropBox extends StatelessWidget {
  final String? name;
  final String hint;
  final String? errorText;
  final VoidCallback? onChange;

  const FileDropBox({
    required this.hint,
    this.name,
    this.errorText,
    this.onChange,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = name;
    final error = errorText;
    return Padding(
      padding: const EdgeInsets.only(top: dimen_6, bottom: dimen_22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            foregroundPainter: _DashedBorderPainter(
              color: error == null ? dropBorder : dangerColor,
              radius: 22,
              strokeWidth: 2,
            ),
            child: Container(
              padding: const EdgeInsets.all(dimen_16),
              decoration: BoxDecoration(
                color: surfaceWhite,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Container(
                    width: dimen_46,
                    height: dimen_54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: chosen == null ? brandSoft : dangerSoft,
                      borderRadius: BorderRadius.circular(dimen_10),
                    ),
                    child: chosen == null
                        ? const StrokeIcon(
                            StrokeIcons.upload,
                            size: dimen_22,
                            color: brandPrimary,
                          )
                        : const Text('PDF', style: fileBadgeLabel),
                  ),
                  const SizedBox(width: dimen_14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chosen ?? 'Choose your book',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: fileName,
                        ),
                        const SizedBox(height: dimen_2),
                        Text(hint, style: fieldHint),
                      ],
                    ),
                  ),
                  const SizedBox(width: dimen_14),
                  Material(
                    color: brandSoft,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onChange,
                      child: Container(
                        height: 34,
                        padding:
                            const EdgeInsets.symmetric(horizontal: dimen_16),
                        alignment: Alignment.center,
                        child: Text(
                          chosen == null ? 'Choose' : 'Change',
                          style: smallButtonLabel.copyWith(
                            color: brandPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: dimen_7),
            Text(error, style: fieldError),
          ],
        ],
      ),
    );
  }
}

/// Rounded rectangle outline made of dashes.
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;

  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            inset,
            inset,
            size.width - strokeWidth,
            size.height - strokeWidth,
          ),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    const dash = 6.0;
    const gap = 5.0;
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            math.min(distance + dash, metric.length),
          ),
          paint,
        );
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
