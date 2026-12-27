import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';

abstract class BookUploadRemoteDataSource {
  Future<BookUploadTicket> createBook(BookUploadDraft draft);

  Future<void> uploadFile(BookUploadTicket ticket, BookUploadDraft draft);

  Future<void> completeUpload(BookUploadTicket ticket);

  Future<void> discardUpload(BookUploadTicket ticket);
}
