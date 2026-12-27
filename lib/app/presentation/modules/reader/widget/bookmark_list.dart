import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/bookmark_entry.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The Bookmarks tab: one white card per bookmarked page, with a hint under
/// them on how to add and remove one. Tapping a card goes to its page;
/// pressing and holding it asks to remove the bookmark.
class BookmarkList extends StatelessWidget {
  final List<BookmarkEntry> entries;
  final ValueChanged<int>? onPageSelected;
  final ValueChanged<BookmarkEntry>? onRemove;

  const BookmarkList({
    required this.entries,
    this.onPageSelected,
    this.onRemove,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      // The cards, then the hint.
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == entries.length) {
          return const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Text(
              'Tap the bookmark icon in the reader to save a page. '
              'Press and hold a bookmark to remove it.',
              textAlign: TextAlign.center,
              style: footHint,
            ),
          );
        }
        final entry = entries[index];
        final onSelected = onPageSelected;
        final remove = onRemove;
        return _BookmarkCard(
          entry: entry,
          onTap: onSelected == null ? null : () => onSelected(entry.page),
          onLongPress: remove == null ? null : () => remove(entry),
        );
      },
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  final BookmarkEntry entry;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _BookmarkCard({required this.entry, this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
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
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    const SvgIcon(
                      SvgIcons.bookmark,
                      size: 20,
                      color: brandPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _bookmarkTitle,
                      ),
                    ),
                    // A bookmark with a name shows its page beside it. One
                    // without is already called "Page N".
                    if (entry.label != null) ...[
                      const SizedBox(width: 12),
                      Text('Page ${entry.page}', style: _bookmarkPage),
                    ],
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

const TextStyle _bookmarkTitle = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: inkPrimary,
);

const TextStyle _bookmarkPage = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12,
  fontWeight: FontWeight.w600,
  color: inkTertiary,
);
