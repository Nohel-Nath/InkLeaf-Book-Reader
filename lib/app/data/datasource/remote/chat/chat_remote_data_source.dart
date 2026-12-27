import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';

abstract class ChatRemoteDataSource {
  Future<List<ChatThreadEntity>> getThreads(String bookId);

  Future<ChatThreadEntity> createThread({
    required String bookId,
    required String title,
  });

  Future<void> deleteThread(String threadId);

  Future<List<ChatMessageEntity>> getMessages(String threadId);

  Future<ChatMessageEntity> addMessage({
    required String threadId,
    required ChatRole role,
    required String content,
    List<int> pageRefs,
  });

  Future<String> askBook(AskBookRequest request);
}
