import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';

/// Whether a book already has its cover saved on the server.
class HasBookCoverUseCase {
  final BookCoverRepository _repository;

  const HasBookCoverUseCase(this._repository);

  Future<Result<bool>> call(String bookId) => _repository.hasCover(bookId);
}
