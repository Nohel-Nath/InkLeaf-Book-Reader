import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';

abstract class BookUploadRepository {
  /// Creates the record for a new book owned by the signed-in reader. It is
  /// private, and still processing until [completeUpload].
  Future<Result<BookUploadTicket>> createBook(BookUploadDraft draft);

  /// Sends the PDF of [draft] to the place [ticket] points to.
  Future<Result<void>> uploadFile(
    BookUploadTicket ticket,
    BookUploadDraft draft,
  );

  /// Marks the book ready to open, once its file is in storage.
  Future<Result<void>> completeUpload(BookUploadTicket ticket);

  /// Removes the book's record and file. Used when an upload fails or is
  /// cancelled. It never fails: whatever cannot be removed is left behind.
  Future<void> discardUpload(BookUploadTicket ticket);
}
