import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';

abstract class ClassicBookRepository {
  /// Uploads the PDF of [draft] and publishes it to Explore as a free
  /// classic. If anything fails, nothing is left half-published.
  Future<Result<ClassicBookEntity>> addClassicBook(ClassicBookDraft draft);

  /// How many classic books are live in Explore right now.
  Future<Result<int>> getLiveClassicCount();

  /// Every classic book, newest first.
  Future<Result<List<ClassicBookEntity>>> getClassicBooks();

  /// Saves new details for a classic book and returns the saved book.
  Future<Result<ClassicBookEntity>> updateClassicBook(ClassicBookUpdate update);

  /// Deletes a classic book and its PDF. Readers can no longer open it.
  Future<Result<void>> deleteClassicBook(String id);
}
