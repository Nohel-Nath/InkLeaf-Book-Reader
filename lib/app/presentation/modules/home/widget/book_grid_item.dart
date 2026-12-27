import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/preparing_veil.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/progress_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/status_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A book in the two-column grid: a full-width cover, its title, and a line
/// with its badge and how far along the reader is. A book still being
/// prepared shows a "Preparing" veil on its cover and cannot be opened.
class BookGridItem extends StatelessWidget {
  final BookItem book;
  final VoidCallback? onTap;

  /// Shows the round "more options" button over the cover's top-right corner.
  final bool showMore;
  final VoidCallback? onMore;

  const BookGridItem({
    required this.book,
    this.onTap,
    this.showMore = false,
    this.onMore,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (!showMore) return _buildItem();
    return Stack(
      children: [
        _buildItem(),
        Positioned(
          top: dimen_8,
          right: dimen_8,
          child: _MoreButton(title: book.title, onTap: onMore),
        ),
      ],
    );
  }

  Widget _buildItem() {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: book.isProcessing ? null : onTap,
        onLongPress: showMore ? onMore : null,
        borderRadius: BorderRadius.circular(dimen_12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                return BookCover(
                  bookId: book.id,
                  title: book.title,
                  colorStart: book.coverStart,
                  colorEnd: book.coverEnd,
                  width: constraints.maxWidth,
                  fontSize: 15,
                  overlay: book.isProcessing ? const PreparingVeil() : null,
                );
              },
            ),
            const SizedBox(height: dimen_10),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: gridTitle,
            ),
            if (_showsBar) ...[
              const SizedBox(height: dimen_6),
              ProgressBar(value: book.progress, height: 4),
            ],
            const SizedBox(height: dimen_6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // The badge gives way when its label is long, so the status
                // beside it always fits.
                Flexible(
                  child: book.isClassic
                      ? const StatusBadge.classic()
                      : book.isAddedAsClassic
                          ? const StatusBadge.addedAsClassic()
                          : book.isNotApproved
                              ? const StatusBadge.notApproved()
                              : StatusBadge.visibility(book.visibility),
                ),
                const SizedBox(width: dimen_6),
                _buildStatus(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool get _showsBar =>
      !book.isProcessing && !book.isFinished && book.hasProgress;

  Widget _buildStatus() {
    if (book.isProcessing) {
      return const Text('Almost ready', style: gridCaption);
    }
    if (book.isFinished) {
      return Text(
        'Finished',
        style: gridCaption.copyWith(
          color: successInk,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    if (!book.hasProgress) return const Text('New', style: gridCaption);
    return Text('${book.percent}%', style: gridCaption);
  }
}

/// Small white round button with three dots.
class _MoreButton extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;

  const _MoreButton({required this.title, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'More options for $title',
      child: DecoratedBox(
        decoration: BoxDecoration(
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
          color: surfaceWhite.withValues(alpha: 0.92),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              width: 30,
              height: 30,
              child: Center(
                child: StrokeIcon(
                  StrokeIcons.more,
                  size: dimen_16,
                  color: inkPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
