import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';

abstract class ChatRepository {
  /// The signed-in reader's chats about [bookId], newest first.
  Future<Result<List<ChatThreadEntity>>> getThreads(String bookId);

  Future<Result<ChatThreadEntity>> createThread({
    required String bookId,
    required String title,
  });

  /// Removes the chat and its messages.
  Future<Result<void>> deleteThread(String threadId);

  Future<Result<List<ChatMessageEntity>>> getMessages(String threadId);

  Future<Result<ChatMessageEntity>> addMessage({
    required String threadId,
    required ChatRole role,
    required String content,
    List<int> pageRefs,
  });

  /// Asks the AI [request] and returns its answer.
  Future<Result<String>> askBook(AskBookRequest request);
}
