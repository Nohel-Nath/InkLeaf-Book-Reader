import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// 40 px white round button with a soft shadow, like the back and search
/// buttons, holding any icon.
class ReaderCircleButton extends StatelessWidget {
  final Widget child;
  final String semanticLabel;
  final VoidCallback? onPressed;

  const ReaderCircleButton({
    required this.child,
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
            child: SizedBox(width: 40, height: 40, child: Center(child: child)),
          ),
        ),
      ),
    );
  }
}
