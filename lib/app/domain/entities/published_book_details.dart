/// What a reader says about a published book they ask to share (the "Other"
/// choice), so the admin can check its copyright. Already checked and cleaned
/// up.
class PublishedBookDetails {
  final String title;
  final String author;

  /// Which edition or translation this is.
  final String edition;
  final String? publisher;

  /// The year this edition was published.
  final int? publicationYear;

  const PublishedBookDetails({
    required this.title,
    required this.author,
    required this.edition,
    this.publisher,
    this.publicationYear,
  });
}
