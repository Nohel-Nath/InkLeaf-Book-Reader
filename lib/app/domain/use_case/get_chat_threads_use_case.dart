import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class GetChatThreadsUseCase {
  final ChatRepository _repository;

  const GetChatThreadsUseCase(this._repository);

  Future<Result<List<ChatThreadEntity>>> call(String bookId) {
    return _repository.getThreads(bookId);
  }
}
