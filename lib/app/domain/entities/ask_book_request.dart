import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';

/// The text of one page of the book, sent to the AI.
class BookPageText {
  /// The page, starting at 1.
  final int page;
  final String text;

  const BookPageText({required this.page, required this.text});
}

/// A question about a book, with what the AI needs to answer it.
class AskBookRequest {
  final String bookId;
  final String question;

  /// The earlier messages of the chat, oldest first, without [question].
  final List<ChatMessageEntity> history;
  final int currentPage;
  final List<BookPageText> pages;

  const AskBookRequest({
    required this.bookId,
    required this.question,
    required this.history,
    required this.currentPage,
    required this.pages,
  });
}
