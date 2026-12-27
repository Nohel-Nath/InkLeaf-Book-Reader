import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/contents_entry.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The Contents tab: the chapters and sections of the book with the page each
/// one starts on. The section being read is lifted onto a white card.
///
/// A sliver, so a long contents list builds only the rows on screen.
class ContentsList extends StatelessWidget {
  final List<ContentsEntry> entries;

  /// True while the contents are still being read from the PDF.
  final bool isLoading;
  final ValueChanged<int>? onPageSelected;

  const ContentsList({
    required this.entries,
    this.isLoading = false,
    this.onPageSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text(
            'Loading contents…',
            textAlign: TextAlign.center,
            style: footHint,
          ),
        ),
      );
    }
    if (entries.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text(
            "This book doesn't have a contents list.",
            textAlign: TextAlign.center,
            style: footHint,
          ),
        ),
      );
    }
    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final onSelected = onPageSelected;
        return _ContentsRow(
          entry: entry,
          onTap: onSelected == null ? null : () => onSelected(entry.page),
        );
      },
    );
  }
}

class _ContentsRow extends StatelessWidget {
  final ContentsEntry entry;
  final VoidCallback? onTap;

  const _ContentsRow({required this.entry, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isCurrent = entry.isCurrent;
    final isSub = entry.isSubsection;
    final textColor =
        isCurrent ? brandPrimary : (isSub ? inkSecondary : inkPrimary);

    return Semantics(
      button: true,
      selected: isCurrent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: shadowTint.withValues(alpha: 0.2),
                    offset: const Offset(0, 4),
                    blurRadius: 14,
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: isCurrent ? surfaceWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(isSub ? 32 : 16, 15, 16, 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      entry.title,
                      style: _rowTitle.copyWith(
                        fontSize: isSub ? 14 : 15,
                        color: textColor,
                        fontWeight:
                            isCurrent ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${entry.page}',
                    style: _rowPage.copyWith(
                      color: isCurrent ? brandPrimary : inkTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const TextStyle _rowTitle = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 15,
  fontWeight: FontWeight.w400,
  color: inkPrimary,
);

const TextStyle _rowPage = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13.5,
  fontWeight: FontWeight.w400,
  color: inkTertiary,
);
