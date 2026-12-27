import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';

abstract class BookRepository {
  /// Every book the signed-in reader has uploaded, newest upload first.
  Future<Result<List<BookEntity>>> getMyBooks();

  /// Gives the reader's book a new title.
  Future<Result<void>> renameBook({required String id, required String title});

  /// Makes the reader's private book Protected (its password is asked on
  /// every open), or takes the protection off again.
  Future<Result<void>> setProtected({
    required String id,
    required bool isProtected,
  });

  /// Sends the reader's private book to the admin to be shared in Explore.
  /// [kind] is 'notes', 'writing' or 'book'. A 'book' (a published book)
  /// comes with [details] for the admin's copyright check.
  Future<Result<void>> submitForReview({
    required String id,
    required String kind,
    required String? description,
    PublishedBookDetails? details,
  });

  /// Takes the reader's public book out of Explore (back to private).
  Future<Result<void>> stopSharing(String id);

  /// Deletes the reader's book: its file and its record, which also removes
  /// their progress, marks, bookmarks and chats for it.
  Future<Result<void>> deleteBook(String id);

  /// The signed-in reader's own books and notes, newest first, at most
  /// [limit] of them.
  Future<Result<List<BookEntity>>> getMyRecentBooks({required int limit});

  /// The free classics the admin added that are live in Explore, newest
  /// first, at most [limit] of them.
  Future<Result<List<BookEntity>>> getRecentClassicBooks({required int limit});
}
