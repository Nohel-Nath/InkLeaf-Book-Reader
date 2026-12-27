import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/bookmark_repository.dart';

class RemoveBookmarkUseCase {
  final BookmarkRepository _repository;

  const RemoveBookmarkUseCase(this._repository);

  Future<Result<void>> call(String id) => _repository.removeBookmark(id);
}
