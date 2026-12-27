import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/icon_stat.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_item.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/progress_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/status_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// An item in Explore: cover, title, who wrote it, its facts, the reader's
/// own progress if they started it, and a flag button to report it.
class ExploreItemCard extends StatelessWidget {
  final ExploreItem item;
  final VoidCallback? onTap;
  final VoidCallback? onReport;

  const ExploreItemCard({
    required this.item,
    this.onTap,
    this.onReport,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: dimen_12),
      decoration: BoxDecoration(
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
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(dimen_14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BookCover(
                        bookId: item.id,
                        title: item.title,
                        colorStart: item.coverStart,
                        colorEnd: item.coverEnd,
                        width: 62,
                      ),
                      const SizedBox(width: dimen_14),
                      Expanded(child: _buildMeta()),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: dimen_8, right: dimen_8),
              child: IconButton(
                tooltip: 'Report ${item.title}',
                onPressed: onReport,
                icon: const StrokeIcon(
                  StrokeIcons.flag,
                  size: 17,
                  color: inkTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: requestTitle,
        ),
        const SizedBox(height: 5),
        if (item.byline.isNotEmpty)
          Row(
            children: [
              if (item.sharerInitials != null) ...[
                Container(
                  width: dimen_20,
                  height: dimen_20,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: brandSoft,
                  ),
                  child: Text(
                    item.sharerInitials!,
                    style: requestAvatarInitials,
                  ),
                ),
                const SizedBox(width: dimen_6),
              ] else ...[
                const StrokeIcon(
                  StrokeIcons.feather,
                  size: 13,
                  color: inkSecondary,
                ),
                const SizedBox(width: dimen_6),
              ],
              Flexible(
                child: Text(
                  item.byline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: requestByline,
                ),
              ),
            ],
          ),
        if (item.edition != null)
          Padding(
            padding: const EdgeInsets.only(top: dimen_4),
            child: Text(
              item.edition!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: requestStat,
            ),
          ),
        if (item.isClassic) ...[
          const SizedBox(height: dimen_6),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(
              icon: StrokeIcons.shield,
              label: item.year == null
                  ? 'Free classic'
                  : 'Free classic, ${item.year}',
              background: brandSoft,
              foreground: brandPrimary,
            ),
          ),
        ],
        const SizedBox(height: dimen_7),
        Wrap(
          spacing: dimen_12,
          runSpacing: dimen_4,
          children: [
            if (item.pages != null)
              IconStat(icon: StrokeIcons.file, label: '${item.pages} pages'),
            IconStat(
              icon: StrokeIcons.user,
              label: '${_count(item.readers)} '
                  '${item.readers == 1 ? 'reader' : 'readers'}',
            ),
          ],
        ),
        if (item.hasProgress) ...[
          const SizedBox(height: 9),
          ProgressBar(value: item.progress, height: 6),
          const SizedBox(height: dimen_6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.isFinished
                    ? 'Finished'
                    : "You're on page ${item.shownPage}",
                style: requestStat,
              ),
              Text('${item.percent}%', style: requestStat),
            ],
          ),
        ],
      ],
    );
  }

  /// 1240 -> "1.2k"
  static String _count(int n) {
    if (n < 1000) return '$n';
    final k = (n / 1000).toStringAsFixed(1);
    return '${k.endsWith('.0') ? k.substring(0, k.length - 2) : k}k';
  }
}
