/// What the Reader hands to the chat screens when it opens them.
class ReaderChatArgs {
  final String bookId;
  final String bookTitle;

  /// The book's PDF on the phone, whose text the AI is given.
  final String filePath;
  final int pageCount;

  /// The page being read, starting at 1.
  final int currentPage;

  /// An old chat to reopen, or null to start a new one.
  final String? threadId;

  /// Text the reader selected, to ask about.
  final String? quote;

  const ReaderChatArgs({
    required this.bookId,
    required this.bookTitle,
    required this.filePath,
    required this.pageCount,
    required this.currentPage,
    this.threadId,
    this.quote,
  });
}
