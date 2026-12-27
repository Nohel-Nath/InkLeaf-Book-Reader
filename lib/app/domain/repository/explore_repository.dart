import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';

abstract class ExploreRepository {
  /// Everything live in Explore (classics and readers' notes), newest first,
  /// with the signed-in reader's own progress in each.
  Future<Result<List<ExploreItemEntity>>> getItems();
}
