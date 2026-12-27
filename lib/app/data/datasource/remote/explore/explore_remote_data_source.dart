import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';

abstract class ExploreRemoteDataSource {
  Future<List<ExploreItemEntity>> getItems();
}
