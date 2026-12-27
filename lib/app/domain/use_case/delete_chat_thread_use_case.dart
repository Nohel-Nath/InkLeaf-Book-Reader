import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class DeleteChatThreadUseCase {
  final ChatRepository _repository;

  const DeleteChatThreadUseCase(this._repository);

  Future<Result<void>> call(String threadId) {
    return _repository.deleteThread(threadId);
  }
}
