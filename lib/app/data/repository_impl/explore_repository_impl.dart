import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/explore/explore_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';

class ExploreRepositoryImpl implements ExploreRepository {
  final ExploreRemoteDataSource _dataSource;

  ExploreRepositoryImpl(this._dataSource);

  @override
  Future<Result<List<ExploreItemEntity>>> getItems() async {
    try {
      return Result.ok(await _dataSource.getItems());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
