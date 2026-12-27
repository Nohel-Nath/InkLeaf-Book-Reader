import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// The books for Home's "Recent uploads": at most [maxBooks], the reader's
/// own books and notes first (newest first), and any remaining places filled
/// with the admin's most recently added classics.
///
/// So a reader with 7 books sees their 5 newest; with 2 books, those 2 and
/// the admin's 3 newest; with none, the admin's 5 newest. If there is
/// nothing from either source the list is empty.
class GetRecentBooksUseCase extends NoParamUseCase<List<BookEntity>> {
  static const int maxBooks = 5;

  final BookRepository _repository;

  const GetRecentBooksUseCase(this._repository);

  @override
  Future<Result<List<BookEntity>>> call() async {
    final mine = await _repository.getMyRecentBooks(limit: maxBooks);
    final ownBooks = switch (mine) {
      Ok(:final value) => value.take(maxBooks).toList(),
      Error() => null,
    };
    if (ownBooks == null) return mine;

    final remaining = maxBooks - ownBooks.length;
    if (remaining <= 0) return Result.ok(ownBooks);

    final classics = await _repository.getRecentClassicBooks(limit: remaining);
    return switch (classics) {
      Ok(:final value) => Result.ok([...ownBooks, ...value.take(remaining)]),
      Error() => classics,
    };
  }
}
