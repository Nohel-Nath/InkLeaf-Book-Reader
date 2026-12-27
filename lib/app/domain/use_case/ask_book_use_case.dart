import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class AskBookUseCase {
  final ChatRepository _repository;

  const AskBookUseCase(this._repository);

  Future<Result<String>> call(AskBookRequest request) {
    return _repository.askBook(request);
  }
}
