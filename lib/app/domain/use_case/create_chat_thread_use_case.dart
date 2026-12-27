import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class CreateChatThreadUseCase {
  final ChatRepository _repository;

  const CreateChatThreadUseCase(this._repository);

  Future<Result<ChatThreadEntity>> call({
    required String bookId,
    required String title,
  }) {
    return _repository.createThread(bookId: bookId, title: title);
  }
}
