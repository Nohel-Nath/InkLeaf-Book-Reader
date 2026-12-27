/// Where this reader stopped in a book.
class ReadingProgressEntity {
  /// The page last read, starting at 1.
  final int lastPage;

  /// How many pages the book has, when known.
  final int? totalPages;

  /// The position inside the page, 0 to 1. Both reading modes show one whole
  /// page at a time, so this is 0 for now.
  final double pageOffset;

  /// The zoom in percent (100 is the whole page).
  final int zoomPercent;

  /// Whether the reader has reached the last page.
  final bool isFinished;

  const ReadingProgressEntity({
    required this.lastPage,
    this.totalPages,
    this.pageOffset = 0,
    this.zoomPercent = 100,
    this.isFinished = false,
  });
}