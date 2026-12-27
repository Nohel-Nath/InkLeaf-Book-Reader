import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// One row in a profile group: a tinted icon tile, a label and, at the far
/// end, a chevron or a custom [trailing] widget.
class ProfileListItem extends StatelessWidget {
  final StrokeIcons icon;
  final String label;
  final VoidCallback? onTap;

  /// Replaces the chevron, for example the Swipe / Scroll switch.
  final Widget? trailing;

  /// Red styling for destructive actions.
  final bool isDanger;

  /// Show the chevron at the end. Ignored when [trailing] is set.
  final bool showChevron;

  const ProfileListItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.trailing,
    this.isDanger = false,
    this.showChevron = true,
    super.key,
  });

  static const double _tileSize = 38;

  @override
  Widget build(BuildContext context) {
    final accent = isDanger ? dangerColor : brandPrimary;
    final tileColor = isDanger ? dangerSoft : brandSoft;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: dimen_16,
          vertical: dimen_12,
        ),
        child: Row(
          children: [
            Container(
              width: _tileSize,
              height: _tileSize,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(dimen_12),
              ),
              child: Center(
                child: StrokeIcon(icon, size: 18, color: accent),
              ),
            ),
            const SizedBox(width: dimen_14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isDanger
                    ? listItemLabel.copyWith(color: dangerColor)
                    : listItemLabel,
              ),
            ),
            if (trailing != null)
              trailing!
            else if (showChevron)
              const StrokeIcon(
                StrokeIcons.chevronRight,
                size: 18,
                color: inkTertiary,
              ),
          ],
        ),
      ),
    );
  }
}
