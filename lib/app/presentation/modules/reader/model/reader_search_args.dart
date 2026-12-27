/// What the Reader hands to the Search screen when it opens it.
class ReaderSearchArgs {
  /// The book's PDF on the phone, whose text is searched.
  final String filePath;
  final int pageCount;

  const ReaderSearchArgs({
    required this.filePath,
    required this.pageCount,
  });
}
