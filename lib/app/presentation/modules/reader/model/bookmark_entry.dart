/// One bookmarked page, as the Bookmarks tab shows it.
class BookmarkEntry {
  final String id;

  /// The bookmarked page, starting at 1.
  final int page;

  /// A name for the bookmark, or null (it is then shown as "Page N").
  final String? label;

  const BookmarkEntry({required this.id, required this.page, this.label});

  /// What the card calls the bookmark.
  String get title => label ?? 'Page $page';
}
