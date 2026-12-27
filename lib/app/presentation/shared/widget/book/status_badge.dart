import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Small pill with an icon and a label.
class StatusBadge extends StatelessWidget {
  final StrokeIcons icon;
  final String label;
  final Color background;
  final Color foreground;

  const StatusBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    super.key,
  });

  /// The badge for a free classic added by the admin.
  const StatusBadge.classic({Key? key})
      : this(
          key: key,
          icon: StrokeIcons.shield,
          label: 'Free classic',
          background: brandSoft,
          foreground: brandPrimary,
        );

  /// The badge for a private book the admin added to Classic books.
  const StatusBadge.addedAsClassic({Key? key})
      : this(
          key: key,
          icon: StrokeIcons.check,
          label: 'Added to Classic books',
          background: successSoft,
          foreground: successInk,
        );

  /// The badge for a private book the admin turned down for Explore.
  const StatusBadge.notApproved({Key? key})
      : this(
          key: key,
          icon: StrokeIcons.flag,
          label: 'Not approved',
          background: dangerSoft,
          foreground: dangerColor,
        );

  /// The badge for a book's [visibility]: Private, In review or Public.
  factory StatusBadge.visibility(BookVisibility visibility, {Key? key}) {
    return switch (visibility) {
      BookVisibility.public => StatusBadge(
          key: key,
          icon: StrokeIcons.globe,
          label: 'Public',
          background: successSoft,
          foreground: successInk,
        ),
      BookVisibility.inReview => StatusBadge(
          key: key,
          icon: StrokeIcons.clock,
          label: 'In review',
          background: reviewSoft,
          foreground: reviewInk,
        ),
      BookVisibility.protected => StatusBadge(
          key: key,
          icon: StrokeIcons.key,
          label: 'Protected',
          background: brandSoft,
          foreground: brandPrimary,
        ),
      BookVisibility.private => StatusBadge(
          key: key,
          icon: StrokeIcons.lock,
          label: 'Private',
          background: neutralBadgeSoft,
          foreground: inkSecondary,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: dimen_8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StrokeIcon(icon, size: 12, color: foreground),
          const SizedBox(width: dimen_4),
          // A long label gives way instead of overflowing a narrow card.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: badgeLabel.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
