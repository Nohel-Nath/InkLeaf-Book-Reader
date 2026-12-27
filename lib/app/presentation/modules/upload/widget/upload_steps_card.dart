import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/upload/model/upload_step.dart';
import 'package:inkleaf/app/presentation/shared/widget/arc_spinner.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// White card listing each step of the upload with its state: done, in
/// progress, or still to come.
class UploadStepsCard extends StatelessWidget {
  final List<UploadStep> steps;

  const UploadStepsCard({required this.steps, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: dimen_16, vertical: 6),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            _StepRow(step: steps[i], isLast: i == steps.length - 1),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final UploadStep step;
  final bool isLast;

  const _StepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final isPending = step.status == UploadStepStatus.pending;
    final caption = step.caption;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: dimen_12),
      decoration: BoxDecoration(
        border:
            isLast ? null : const Border(bottom: BorderSide(color: lineColor)),
      ),
      child: Row(
        children: [
          _StepMarker(step: step),
          const SizedBox(width: dimen_12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: stepTitle.copyWith(
                    color: isPending ? inkTertiary : inkPrimary,
                  ),
                ),
                if (caption != null) ...[
                  const SizedBox(height: dimen_1),
                  Text(caption, style: stepCaption),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepMarker extends StatelessWidget {
  final UploadStep step;

  const _StepMarker({required this.step});

  @override
  Widget build(BuildContext context) {
    final (background, child) = switch (step.status) {
      UploadStepStatus.done => (
          successSoft,
          const StrokeIcon(
            StrokeIcons.check,
            size: 15,
            color: successInk,
            strokeWidth: 2.4,
          ),
        ),
      UploadStepStatus.active => (
          brandSoft,
          const ArcSpinner(
            size: 14,
            strokeWidth: 2.5,
            trackColor: spinnerTrack,
            arcColor: brandPrimary,
          ),
        ),
      UploadStepStatus.failed => (
          dangerSoft,
          const StrokeIcon(StrokeIcons.flag, size: 14, color: dangerColor),
        ),
      UploadStepStatus.pending => (
          neutralBadgeSoft,
          StrokeIcon(
            step.pendingIcon ?? StrokeIcons.clock,
            size: 14,
            color: inkTertiary,
          ),
        ),
    };
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: child,
    );
  }
}
