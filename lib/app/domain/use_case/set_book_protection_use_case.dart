import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// Makes one of the reader's private books Protected, or takes the
/// protection off again.
class SetBookProtectionUseCase {
  final BookRepository _repository;

  const SetBookProtectionUseCase(this._repository);

  Future<Result<void>> call({required String id, required bool isProtected}) {
    return _repository.setProtected(id: id, isProtected: isProtected);
  }
}
