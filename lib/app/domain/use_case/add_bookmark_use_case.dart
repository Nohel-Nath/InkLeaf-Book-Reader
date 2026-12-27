import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';
import 'package:inkleaf/app/domain/repository/bookmark_repository.dart';

class AddBookmarkUseCase {
  final BookmarkRepository _repository;

  const AddBookmarkUseCase(this._repository);

  Future<Result<BookmarkEntity>> call({
    required String bookId,
    required int page,
    String? label,
  }) {
    return _repository.addBookmark(bookId: bookId, page: page, label: label);
  }
}
