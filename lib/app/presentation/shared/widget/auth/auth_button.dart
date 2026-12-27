import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Full-width primary button (54px tall, 18px corners) used across auth screens.
class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  /// Shows a spinner in place of the label and ignores taps.
  final bool isLoading;

  /// Optional line icon shown before the label.
  final StrokeIcons? icon;

  /// Red button without the brand glow, for destructive actions.
  final bool isDanger;

  const AuthButton({
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isDanger = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(dimen_18),
          boxShadow: enabled && !isDanger
              ? [
                  BoxShadow(
                    color: brandPrimary.withValues(alpha: 0.8),
                    offset: const Offset(0, 10),
                    blurRadius: 22,
                    spreadRadius: -10,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: isDanger ? dangerColor : brandPrimary,
          borderRadius: BorderRadius.circular(dimen_18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            child: SizedBox(
              width: double.infinity,
              height: dimen_54,
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: dimen_22,
                        height: dimen_22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: surfaceWhite,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (icon != null) ...[
                            StrokeIcon(
                              icon!,
                              size: dimen_20,
                              color: surfaceWhite,
                            ),
                            const SizedBox(width: dimen_8),
                          ],
                          Text(label, style: buttonLabel),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
