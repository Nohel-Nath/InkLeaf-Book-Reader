import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// 40px tinted button used for the actions on admin cards.
class AdminSmallButton extends StatelessWidget {
  final String label;
  final StrokeIcons? icon;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;

  const AdminSmallButton({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(dimen_12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: dimen_40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                StrokeIcon(icon!, size: dimen_16, color: foreground),
                const SizedBox(width: dimen_6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: smallButtonLabel.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
