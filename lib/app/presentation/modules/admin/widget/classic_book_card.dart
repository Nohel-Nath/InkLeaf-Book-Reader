import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_small_button.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/icon_stat.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/utils/file_size_format.dart';

/// A classic book in the admin's list: cover, details, and Edit / Delete.
class ClassicBookCard extends StatelessWidget {
  final ClassicBookEntity book;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ClassicBookCard({
    required this.book,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final (start, end) = coverColorsFor(book.title);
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
                bookId: book.id,
                title: book.title,
                colorStart: start,
                colorEnd: end,
                width: 62,
              ),
              const SizedBox(width: dimen_14),
              Expanded(child: _buildMeta()),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: dimen_12),
            child: Row(
              children: [
                Expanded(
                  child: AdminSmallButton(
                    label: 'Edit',
                    icon: StrokeIcons.edit,
                    background: brandSoft,
                    foreground: brandPrimary,
                    onPressed: onEdit,
                  ),
                ),
                const SizedBox(width: dimen_8),
                Expanded(
                  child: AdminSmallButton(
                    label: 'Delete',
                    icon: StrokeIcons.trash,
                    background: dangerSoft,
                    foreground: dangerColor,
                    onPressed: onDelete,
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
    final pages = book.pageCount;
    final size = book.fileSizeBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: requestTitle,
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const StrokeIcon(
              StrokeIcons.feather,
              size: dimen_13,
              color: inkSecondary,
            ),
            const SizedBox(width: dimen_6),
            Flexible(
              child: Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: requestByline,
              ),
            ),
          ],
        ),
        const SizedBox(height: dimen_6),
        Wrap(
          spacing: dimen_6,
          runSpacing: dimen_4,
          children: [
            _Badge(
              icon: StrokeIcons.shield,
              label: 'Free classic, ${book.firstPublished}',
              background: brandSoft,
              foreground: brandPrimary,
            ),
            if (!book.isLive)
              const _Badge(
                icon: StrokeIcons.clock,
                label: 'Not live',
                background: Color(0xFFFFF1D1),
                foreground: Color(0xFF9A5B00),
              ),
          ],
        ),
        if (pages != null || size != null) ...[
          const SizedBox(height: dimen_7),
          Wrap(
            spacing: dimen_12,
            runSpacing: dimen_4,
            children: [
              if (pages != null)
                IconStat(icon: StrokeIcons.file, label: '$pages pages'),
              if (size != null)
                IconStat(icon: StrokeIcons.upload, label: formatFileSize(size)),
            ],
          ),
        ],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final StrokeIcons icon;
  final String label;
  final Color background;
  final Color foreground;

  const _Badge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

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
          Text(label, style: badgeLabel.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
