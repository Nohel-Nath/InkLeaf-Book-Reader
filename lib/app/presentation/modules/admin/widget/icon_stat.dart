import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A small icon followed by a short fact, e.g. a file icon and "18 pages".
class IconStat extends StatelessWidget {
  final StrokeIcons icon;
  final String label;

  const IconStat({required this.icon, required this.label, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StrokeIcon(icon, size: dimen_13, color: inkSecondary),
        const SizedBox(width: dimen_4),
        Text(label, style: requestStat),
      ],
    );
  }
}
