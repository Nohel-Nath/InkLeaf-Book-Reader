import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';

/// The number of readers' notes and writing currently live in Explore.
class GetLiveNotesCountUseCase extends NoParamUseCase<int> {
  final ReviewRepository _repository;

  const GetLiveNotesCountUseCase(this._repository);

  @override
  Future<Result<int>> call() => _repository.getLiveNotesCount();
}
