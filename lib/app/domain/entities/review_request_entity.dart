/// A reader's request to share their own notes or writing in Explore, waiting
/// for the admin's decision.
class ReviewRequestEntity {
  final String bookId;
  final String title;

  /// 'notes' or 'writing' (the reader's own work), or 'book' (a published
  /// book the reader asks to share, which comes with the details below).
  final String kind;
  final String? description;

  /// Null until the pages have been counted.
  final int? pageCount;

  /// The size of the submitted PDF, when known.
  final int? fileSizeBytes;
  final DateTime? submittedAt;

  /// The sharer's name, or null if their profile has none.
  final String? sharerName;

  /// For a published book: who wrote it, which edition it is, and who
  /// published it and when. Used to check its copyright.
  final String? author;
  final String? edition;
  final String? publisher;
  final int? publicationYear;

  const ReviewRequestEntity({
    required this.bookId,
    required this.title,
    required this.kind,
    this.description,
    this.pageCount,
    this.fileSizeBytes,
    this.submittedAt,
    this.sharerName,
    this.author,
    this.edition,
    this.publisher,
    this.publicationYear,
  });
}
