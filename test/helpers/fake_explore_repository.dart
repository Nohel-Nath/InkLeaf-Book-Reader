import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';

/// An in-memory [ExploreRepository] so tests never touch Supabase.
class FakeExploreRepository implements ExploreRepository {
  /// Everything "live in Explore".
  final List<ExploreItemEntity> items = [];

  /// When set, loading fails with this.
  Exception? failure;

  @override
  Future<Result<List<ExploreItemEntity>>> getItems() async {
    final error = failure;
    if (error != null) return Result.error(error);
    return Result.ok(List.of(items));
  }
}
