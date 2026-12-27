import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';

/// White rounded tile holding a single brand-coloured icon, shown above the
/// heading on the email and password screens.
class AuthIconBadge extends StatelessWidget {
  final StrokeIcons icon;

  const AuthIconBadge({required this.icon, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: dimen_62,
      height: dimen_62,
      margin: const EdgeInsets.only(top: dimen_10, bottom: dimen_22),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_20),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.34),
            offset: const Offset(0, 14),
            blurRadius: 34,
            spreadRadius: -16,
          ),
        ],
      ),
      child: Center(
        child: StrokeIcon(icon, size: dimen_28, color: brandPrimary),
      ),
    );
  }
}
