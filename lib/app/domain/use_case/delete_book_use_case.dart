import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// Deletes one of the reader's books: its file and its record, along with
/// their progress, marks, bookmarks and chats for it.
class DeleteBookUseCase {
  final BookRepository _repository;

  const DeleteBookUseCase(this._repository);

  Future<Result<void>> call({required String id}) {
    return _repository.deleteBook(id);
  }
}
