import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';

abstract class BookRemoteDataSource {
  Future<List<BookEntity>> getMyBooks();

  Future<void> renameBook({required String id, required String title});

  Future<void> setProtected({required String id, required bool isProtected});

  Future<void> submitForReview({
    required String id,
    required String kind,
    required String? description,
    PublishedBookDetails? details,
  });

  Future<void> stopSharing(String id);

  Future<void> deleteBook(String id);

  Future<List<BookEntity>> getMyRecentBooks({required int limit});

  Future<List<BookEntity>> getRecentClassicBooks({required int limit});
}
