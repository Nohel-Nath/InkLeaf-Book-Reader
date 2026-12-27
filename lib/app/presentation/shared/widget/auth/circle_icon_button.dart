import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';

/// Round white icon button with a soft shadow, like the back button.
class CircleIconButton extends StatelessWidget {
  final StrokeIcons icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  const CircleIconButton({
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceWhite,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: shadowTint.withValues(alpha: 0.2),
              offset: const Offset(0, 4),
              blurRadius: 14,
              spreadRadius: -6,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: dimen_40,
              height: dimen_40,
              child: Center(
                child: StrokeIcon(icon, size: dimen_19, color: inkPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
