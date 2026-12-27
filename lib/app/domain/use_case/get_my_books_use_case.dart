import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// Every book the signed-in reader has uploaded, whatever its status, newest
/// upload first. My Library shows these.
class GetMyBooksUseCase extends NoParamUseCase<List<BookEntity>> {
  final BookRepository _repository;

  const GetMyBooksUseCase(this._repository);

  @override
  Future<Result<List<BookEntity>>> call() => _repository.getMyBooks();
}
