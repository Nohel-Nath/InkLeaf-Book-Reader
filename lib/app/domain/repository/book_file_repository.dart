import 'package:inkleaf/app/domain/entities/book_file_progress.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';

abstract class BookFileRepository {
  /// Makes sure the PDF of [book] is on the phone: uses the cached copy if it
  /// is good, otherwise downloads it, reporting progress. Cancelling the
  /// stream stops the download.
  Stream<BookFileProgress> ensureLocalFile(ReaderBook book);

  /// Removes the cached copy of the book with [bookId].
  Future<void> deleteLocalFile(String bookId);
}