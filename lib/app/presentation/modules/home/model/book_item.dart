import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';

/// One book as the Home shelf shows it.
class BookItem {
  final String id;
  final String title;
  final Color coverStart;
  final Color coverEnd;
  final BookVisibility visibility;

  /// A free classic added by the admin, rather than the reader's own book.
  final bool isClassic;

  /// The page the reader is on, or null if the book has not been opened.
  final int? currentPage;
  final int? pageCount;

  /// Still being prepared after upload, so it cannot be opened yet.
  final bool isProcessing;
  final bool isFinished;

  /// When the book was uploaded, and when the reader last read it. Used to
  /// order the library.
  final DateTime? createdAt;
  final DateTime? lastReadAt;

  /// Why the admin turned down the request to share this book, if they did.
  final String? rejectReason;

  /// The admin added this book to Classic books. The book itself is private.
  final bool isAddedAsClassic;

  const BookItem({
    required this.id,
    required this.title,
    required this.coverStart,
    required this.coverEnd,
    required this.visibility,
    this.isClassic = false,
    this.currentPage,
    this.pageCount,
    this.isProcessing = false,
    this.isFinished = false,
    this.createdAt,
    this.lastReadAt,
    this.rejectReason,
    this.isAddedAsClassic = false,
  });

  /// The shelf entry for [book], with this reader's progress in it.
  factory BookItem.fromEntity(BookEntity book) {
    final (start, end) = coverColorsFor(book.title);
    return BookItem(
      id: book.id,
      title: book.title,
      coverStart: start,
      coverEnd: end,
      visibility: book.visibility,
      isClassic: book.isClassic,
      isProcessing: book.isProcessing,
      isFinished: book.isFinished,
      currentPage: book.currentPage,
      pageCount: book.pageCount,
      createdAt: book.createdAt,
      lastReadAt: book.lastReadAt,
      rejectReason: book.rejectReason,
      isAddedAsClassic: book.isAddedAsClassic,
    );
  }

  /// A private book whose last request to be shared was turned down.
  bool get isNotApproved =>
      visibility == BookVisibility.private && rejectReason != null;

  /// Whether the reader has started the book and its length is known.
  bool get hasProgress =>
      currentPage != null && pageCount != null && pageCount! > 0;

  /// The page to show: never past the last page.
  int get shownPage =>
      hasProgress ? currentPage!.clamp(1, pageCount!).toInt() : 0;

  /// How far the reader is, from 0 to 1.
  double get progress => hasProgress ? shownPage / pageCount! : 0;

  int get percent => (progress * 100).round();
}
