/// A public book in Explore: a free classic the admin added, or a reader's
/// own notes or writing the admin approved.
class ExploreItemEntity {
  final String id;
  final String title;
  final bool isClassic;

  /// The classic's author. Null for readers' notes.
  final String? author;

  /// The year a classic was first published.
  final int? firstPublished;

  /// Which edition or translation a classic is.
  final String? edition;

  /// 'notes' or 'writing' for readers' work, 'book' for a classic.
  final String kind;

  /// Who shared readers' notes, or null for a classic or an unnamed profile.
  final String? sharerName;
  final int? pageCount;

  /// How many readers have started it.
  final int readerCount;
  final DateTime? publishedAt;

  /// The page the signed-in reader is on, or null if they have not started
  /// it. Progress is each reader's own.
  final int? currentPage;
  final bool isFinished;

  const ExploreItemEntity({
    required this.id,
    required this.title,
    required this.isClassic,
    required this.kind,
    this.author,
    this.firstPublished,
    this.edition,
    this.sharerName,
    this.pageCount,
    this.readerCount = 0,
    this.publishedAt,
    this.currentPage,
    this.isFinished = false,
  });
}
