/// Who can see a book.
///
/// [protected] books are visible only to their owner, like private ones, but
/// ask for the owner's account password every time they are opened.
enum BookVisibility {
  private('private'),
  protected('protected'),
  inReview('in_review'),
  public('public');

  /// The value stored in the `books.visibility` column.
  final String value;

  const BookVisibility(this.value);

  /// The visibility stored as [value]. Anything unknown is treated as
  /// private, the safest answer.
  static BookVisibility fromValue(String? value) {
    return BookVisibility.values.firstWhere(
      (visibility) => visibility.value == value,
      orElse: () => BookVisibility.private,
    );
  }
}
