import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';

/// Round white back button that sits in the top-left of auth screens.
class CircleBackButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const CircleBackButton({this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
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
            child: const SizedBox(
              width: dimen_40,
              height: dimen_40,
              child: Center(
                child: StrokeIcon(
                  StrokeIcons.back,
                  size: dimen_19,
                  color: inkPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
