import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';

/// The number of classic books currently live in Explore.
class GetLiveClassicCountUseCase extends NoParamUseCase<int> {
  final ClassicBookRepository _repository;

  const GetLiveClassicCountUseCase(this._repository);

  @override
  Future<Result<int>> call() => _repository.getLiveClassicCount();
}
