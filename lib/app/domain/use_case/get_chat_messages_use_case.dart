import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class GetChatMessagesUseCase {
  final ChatRepository _repository;

  const GetChatMessagesUseCase(this._repository);

  Future<Result<List<ChatMessageEntity>>> call(String threadId) {
    return _repository.getMessages(threadId);
  }
}
