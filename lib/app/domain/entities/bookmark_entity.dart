/// One page a reader has bookmarked in a book.
class BookmarkEntity {
  final String id;

  /// The bookmarked page, starting at 1.
  final int page;

  /// A name for the bookmark, or null (it is then shown as "Page N").
  final String? label;

  /// When the bookmark was made, or null when it is not known.
  final DateTime? createdAt;

  const BookmarkEntity({
    required this.id,
    required this.page,
    this.label,
    this.createdAt,
  });
}
