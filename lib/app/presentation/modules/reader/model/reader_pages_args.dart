import 'package:inkleaf/app/presentation/modules/reader/model/bookmark_entry.dart';

/// What the Reader hands to the Pages screen when it opens it.
class ReaderPagesArgs {
  final String bookTitle;

  /// The book's PDF on the phone, used to read its contents list.
  final String filePath;
  final int pageCount;

  /// The page being read, starting at 1.
  final int currentPage;

  /// The reader's bookmarks in this book, in page order.
  final List<BookmarkEntry> bookmarks;

  const ReaderPagesArgs({
    required this.bookTitle,
    required this.filePath,
    required this.pageCount,
    required this.currentPage,
    required this.bookmarks,
  });
}
