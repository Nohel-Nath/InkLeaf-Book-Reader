import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';

abstract class BookmarkRemoteDataSource {
  Future<List<BookmarkEntity>> getBookmarks(String bookId);

  Future<BookmarkEntity> addBookmark({
    required String bookId,
    required int page,
    String? label,
  });

  Future<void> removeBookmark(String id);
}
