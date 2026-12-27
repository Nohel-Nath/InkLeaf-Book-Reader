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

/// The first book on the shelf as a large card: cover, badge, title,
/// progress (once the reader has started it) and a Continue button. A book
/// still being prepared shows the "Preparing" veil instead of the button.
class FeaturedBookCard extends StatelessWidget {
  final BookItem book;
  final VoidCallback? onTap;

  const FeaturedBookCard({required this.book, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.34),
            offset: const Offset(0, 14),
            blurRadius: 34,
            spreadRadius: -16,
          ),
        ],
      ),
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: book.isProcessing ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(dimen_16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(
                  bookId: book.id,
                  title: book.title,
                  colorStart: book.coverStart,
                  colorEnd: book.coverEnd,
                  width: 92,
                  overlay: book.isProcessing ? const PreparingVeil() : null,
                ),
                const SizedBox(width: dimen_16),
                Expanded(child: _buildMeta()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _readLabel {
    if (book.isFinished) return 'Read again';
    return book.hasProgress ? 'Continue' : 'Start reading';
  }

  Widget _buildMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        book.isClassic
            ? const StatusBadge.classic()
            : book.isAddedAsClassic
                ? const StatusBadge.addedAsClassic()
                : book.isNotApproved
                    ? const StatusBadge.notApproved()
                    : StatusBadge.visibility(book.visibility),
        const SizedBox(height: dimen_6),
        Text(book.title, style: featuredTitle),
        if (book.hasProgress) ...[
          const SizedBox(height: dimen_10),
          ProgressBar(value: book.progress),
          const SizedBox(height: dimen_6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Page ${book.shownPage} of ${book.pageCount}',
                style: requestByline,
              ),
              Text('${book.percent}%', style: requestByline),
            ],
          ),
        ],
        const SizedBox(height: dimen_12),
        if (book.isProcessing)
          const Text('Almost ready', style: gridCaption)
        else
          _ReadButton(label: _readLabel),
      ],
    );
  }
}

class _ReadButton extends StatelessWidget {
  final String label;

  const _ReadButton({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: dimen_16),
      decoration: BoxDecoration(
        color: brandPrimary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StrokeIcon(
            StrokeIcons.openBook,
            size: dimen_16,
            color: surfaceWhite,
          ),
          const SizedBox(width: dimen_6),
          Text(
            label,
            style: smallButtonLabel.copyWith(color: surfaceWhite),
          ),
        ],
      ),
    );
  }
}
