import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';

abstract class ReaderRepository {
  /// The book with [id] if the signed-in reader may read it and it is ready.
  /// Fails with `notAvailable` when it does not exist, is not ready, or the
  /// reader may not see it.
  Future<Result<ReaderBook>> getReadableBook(String id);
}