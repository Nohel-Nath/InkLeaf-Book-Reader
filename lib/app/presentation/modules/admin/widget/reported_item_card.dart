import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/reported_item.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_small_button.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/icon_stat.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A reported item: cover, what it is, how many reports it has and when the
/// latest came, the reasons with who reported, and the Open / Dismiss /
/// Remove buttons.
class ReportedItemCard extends StatelessWidget {
  final ReportedItem item;
  final VoidCallback? onOpen;
  final VoidCallback? onDismiss;
  final VoidCallback? onRemove;

  /// How many individual reports to list before "and N more".
  static const int _shownReports = 3;

  const ReportedItemCard({
    required this.item,
    this.onOpen,
    this.onDismiss,
    this.onRemove,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final hidden = item.lines.length - _shownReports;
    return Container(
      margin: const EdgeInsets.only(top: dimen_12),
      padding: const EdgeInsets.all(dimen_14),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                bookId: item.bookId,
                title: item.title,
                colorStart: item.coverStart,
                colorEnd: item.coverEnd,
                width: 52,
              ),
              const SizedBox(width: dimen_12),
              Expanded(child: _buildMeta()),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: dimen_10),
            padding: const EdgeInsets.symmetric(
              horizontal: dimen_12,
              vertical: dimen_10,
            ),
            decoration: BoxDecoration(
              color: softSurface,
              borderRadius: BorderRadius.circular(dimen_12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in item.lines.take(_shownReports))
                  Padding(
                    padding: const EdgeInsets.only(bottom: dimen_6),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: line.reason,
                            style: requestDescription.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(text: ' · ${line.reporter}'),
                          if (line.details != null)
                            TextSpan(text: '\n${line.details}'),
                        ],
                      ),
                      style: requestDescription,
                    ),
                  ),
                if (hidden > 0)
                  Text('and $hidden more', style: requestDescription),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: dimen_12),
            child: Row(
              children: [
                Expanded(
                  child: AdminSmallButton(
                    label: 'Open',
                    icon: StrokeIcons.eye,
                    background: brandSoft,
                    foreground: brandPrimary,
                    onPressed: onOpen,
                  ),
                ),
                const SizedBox(width: dimen_8),
                Expanded(
                  child: AdminSmallButton(
                    label: 'Dismiss',
                    background: brandSoft,
                    foreground: brandPrimary,
                    onPressed: onDismiss,
                  ),
                ),
                const SizedBox(width: dimen_8),
                Expanded(
                  child: AdminSmallButton(
                    label: 'Remove',
                    background: dangerSoft,
                    foreground: dangerColor,
                    onPressed: onRemove,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.title, style: requestTitle),
        const SizedBox(height: 5),
        Text(
          item.byline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: requestByline,
        ),
        const SizedBox(height: dimen_7),
        Wrap(
          spacing: dimen_12,
          runSpacing: dimen_4,
          children: [
            IconStat(
              icon: StrokeIcons.flag,
              label: '${item.reportCount} '
                  '${item.reportCount == 1 ? 'report' : 'reports'}',
            ),
            IconStat(icon: StrokeIcons.clock, label: item.latestAgo),
            if (item.pages != null)
              IconStat(icon: StrokeIcons.file, label: '${item.pages} pages'),
          ],
        ),
      ],
    );
  }
}
