import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';
import 'package:inkleaf/app/domain/repository/bookmark_repository.dart';

class GetBookmarksUseCase {
  final BookmarkRepository _repository;

  const GetBookmarksUseCase(this._repository);

  Future<Result<List<BookmarkEntity>>> call(String bookId) {
    return _repository.getBookmarks(bookId);
  }
}
