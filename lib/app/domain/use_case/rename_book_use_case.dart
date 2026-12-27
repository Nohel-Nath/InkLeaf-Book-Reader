import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Gives one of the reader's books a new title. Extra spaces are removed and
/// an empty or too-long title is refused, so every book is renamed the same
/// way.
class RenameBookUseCase {
  final BookRepository _repository;

  const RenameBookUseCase(this._repository);

  Future<Result<void>> call({required String id, required String title}) {
    final clean = title.trim().replaceAll(RegExp(r'\s+'), ' ');

    final problem = Validators.bookTitle(clean);
    if (problem != null) {
      return Future.value(
        Result.error(
          BookFailure(BookFailureType.invalidTitle, message: problem),
        ),
      );
    }

    return _repository.renameBook(id: id, title: clean);
  }
}
