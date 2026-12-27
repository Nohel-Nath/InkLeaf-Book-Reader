import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/status_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// What the reader can do with a book from its options sheet.
enum BookAction { rename, share, stopSharing, protect, unprotect, delete }

/// Bottom sheet with the options for one book: Rename, Share in Explore (for
/// a private book), Protect with password / Remove protection, and Delete
/// book. It closes with the chosen [BookAction],
/// or null if the reader dismissed it.
class BookOptionsSheet extends StatelessWidget {
  final BookItem book;

  const BookOptionsSheet({required this.book, super.key});

  static Future<BookAction?> show(BuildContext context, BookItem book) {
    return showModalBottomSheet<BookAction>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      builder: (_) => BookOptionsSheet(book: book),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(dimen_20, dimen_10, dimen_20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: dimen_42,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: dimen_16),
                  decoration: BoxDecoration(
                    color: grabHandle,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              _Header(book: book),
              _MenuItem(
                icon: StrokeIcons.edit,
                title: 'Rename',
                subtitle: "Change the book's title",
                onTap: () => Navigator.of(context).pop(BookAction.rename),
              ),
              // A book the admin already added to Classic books has no need
              // to be shared again.
              if (book.visibility == BookVisibility.private &&
                  !book.isAddedAsClassic)
                _MenuItem(
                  icon: StrokeIcons.globe,
                  title: 'Share in Explore',
                  subtitle: 'Only for notes or writing you made yourself',
                  onTap: () => Navigator.of(context).pop(BookAction.share),
                ),
              if (book.visibility == BookVisibility.public)
                _MenuItem(
                  icon: StrokeIcons.lock,
                  title: 'Stop sharing',
                  subtitle: 'Takes it out of Explore and makes it private',
                  onTap: () =>
                      Navigator.of(context).pop(BookAction.stopSharing),
                ),
              if (book.visibility == BookVisibility.private)
                _MenuItem(
                  icon: StrokeIcons.key,
                  title: 'Protect with password',
                  subtitle:
                      'Ask for your account password every time you open it',
                  onTap: () => Navigator.of(context).pop(BookAction.protect),
                ),
              if (book.visibility == BookVisibility.protected)
                _MenuItem(
                  icon: StrokeIcons.lock,
                  title: 'Remove password protection',
                  subtitle: 'Open this book without asking for your password',
                  onTap: () => Navigator.of(context).pop(BookAction.unprotect),
                ),
              _MenuItem(
                icon: StrokeIcons.trash,
                title: 'Delete book',
                subtitle: 'Removes the file, your marks and your chats',
                isDanger: true,
                onTap: () => Navigator.of(context).pop(BookAction.delete),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final BookItem book;

  const _Header({required this.book});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_16),
      child: Row(
        children: [
          BookCover(
            bookId: book.id,
            title: book.title,
            colorStart: book.coverStart,
            colorEnd: book.coverEnd,
            width: 48,
          ),
          const SizedBox(width: dimen_14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: cardTitle,
                ),
                const SizedBox(height: dimen_6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: book.isAddedAsClassic
                      ? const StatusBadge.addedAsClassic()
                      : book.isNotApproved
                          ? const StatusBadge.notApproved()
                          : StatusBadge.visibility(book.visibility),
                ),
                if (book.isNotApproved) ...[
                  const SizedBox(height: dimen_6),
                  Text(
                    '${book.rejectReason}\nIt is private again.',
                    style: radioCaption,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final StrokeIcons icon;
  final String title;
  final String subtitle;
  final bool isDanger;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDanger ? dangerColor : brandPrimary;
    return Padding(
      padding: const EdgeInsets.only(top: dimen_4),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(dimen_18),
          child: Padding(
            padding: const EdgeInsets.all(dimen_12),
            child: Row(
              children: [
                Container(
                  width: dimen_42,
                  height: dimen_42,
                  decoration: BoxDecoration(
                    color: isDanger ? dangerSoft : brandSoft,
                    borderRadius: BorderRadius.circular(dimen_14),
                  ),
                  child: Center(
                    child: StrokeIcon(icon, size: dimen_20, color: color),
                  ),
                ),
                const SizedBox(width: dimen_14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: listItemLabel.copyWith(
                          color: isDanger ? dangerColor : inkPrimary,
                        ),
                      ),
                      const SizedBox(height: dimen_1),
                      Text(subtitle, style: radioCaption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
