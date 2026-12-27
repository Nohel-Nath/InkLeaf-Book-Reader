import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';

/// Every classic book, newest first.
class GetClassicBooksUseCase extends NoParamUseCase<List<ClassicBookEntity>> {
  final ClassicBookRepository _repository;

  const GetClassicBooksUseCase(this._repository);

  @override
  Future<Result<List<ClassicBookEntity>>> call() {
    return _repository.getClassicBooks();
  }
}
