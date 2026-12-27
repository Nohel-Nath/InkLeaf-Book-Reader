import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Full-width secondary button (54px tall, 18px corners). By default it has
/// the soft brand fill; with [isWhite] it is a white button with a shadow.
class SoftButton extends StatelessWidget {
  final String label;
  final StrokeIcons? icon;
  final bool isWhite;
  final VoidCallback? onPressed;

  const SoftButton({
    required this.label,
    this.icon,
    this.isWhite = false,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isWhite ? inkPrimary : brandPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(dimen_18),
        boxShadow: isWhite
            ? [
                BoxShadow(
                  color: shadowTint.withValues(alpha: 0.2),
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                  spreadRadius: -6,
                ),
              ]
            : null,
      ),
      child: Material(
        color: isWhite ? surfaceWhite : brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: double.infinity,
            height: dimen_54,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  StrokeIcon(icon!, size: dimen_19, color: foreground),
                  const SizedBox(width: dimen_8),
                ],
                Text(
                  label,
                  style: isWhite ? whiteButtonLabel : softButtonLabel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
