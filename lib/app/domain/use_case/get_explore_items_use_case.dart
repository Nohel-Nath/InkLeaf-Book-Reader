import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';

/// Everything live in Explore, with the reader's own progress in each.
class GetExploreItemsUseCase extends NoParamUseCase<List<ExploreItemEntity>> {
  final ExploreRepository _repository;

  const GetExploreItemsUseCase(this._repository);

  @override
  Future<Result<List<ExploreItemEntity>>> call() => _repository.getItems();
}
