import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';

abstract class BookmarkRepository {
  /// The signed-in reader's bookmarks in [bookId], in page order.
  Future<Result<List<BookmarkEntity>>> getBookmarks(String bookId);

  /// Bookmarks [page] of [bookId]. Fails if that page is already bookmarked.
  Future<Result<BookmarkEntity>> addBookmark({
    required String bookId,
    required int page,
    String? label,
  });

  /// Removes the bookmark [id]. Removing one that is already gone succeeds.
  Future<Result<void>> removeBookmark(String id);
}
