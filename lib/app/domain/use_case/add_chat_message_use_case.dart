import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class AddChatMessageUseCase {
  final ChatRepository _repository;

  const AddChatMessageUseCase(this._repository);

  Future<Result<ChatMessageEntity>> call({
    required String threadId,
    required ChatRole role,
    required String content,
    List<int> pageRefs = const [],
  }) {
    return _repository.addMessage(
      threadId: threadId,
      role: role,
      content: content,
      pageRefs: pageRefs,
    );
  }
}
