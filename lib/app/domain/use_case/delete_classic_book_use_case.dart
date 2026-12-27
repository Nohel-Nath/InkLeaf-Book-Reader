import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';

/// Deletes a classic book and its PDF.
class DeleteClassicBookUseCase {
  final ClassicBookRepository _repository;

  const DeleteClassicBookUseCase(this._repository);

  Future<Result<void>> call({required String id}) {
    return _repository.deleteClassicBook(id);
  }
}
