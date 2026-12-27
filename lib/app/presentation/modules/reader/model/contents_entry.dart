/// One line of a book's contents list.
class ContentsEntry {
  final String title;

  /// The page the section starts on, starting at 1.
  final int page;

  /// True for a section inside a chapter. It is shown indented and smaller.
  final bool isSubsection;

  /// True for the section the reader is in now.
  final bool isCurrent;

  const ContentsEntry({
    required this.title,
    required this.page,
    this.isSubsection = false,
    this.isCurrent = false,
  });
}
