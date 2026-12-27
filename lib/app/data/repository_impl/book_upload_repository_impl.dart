import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/book_upload/book_upload_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';
import 'package:inkleaf/app/domain/repository/book_upload_repository.dart';

class BookUploadRepositoryImpl implements BookUploadRepository {
  final BookUploadRemoteDataSource _dataSource;

  BookUploadRepositoryImpl(this._dataSource);

  @override
  Future<Result<BookUploadTicket>> createBook(BookUploadDraft draft) {
    return _run(() => _dataSource.createBook(draft));
  }

  @override
  Future<Result<void>> uploadFile(
    BookUploadTicket ticket,
    BookUploadDraft draft,
  ) {
    return _run(() => _dataSource.uploadFile(ticket, draft));
  }

  @override
  Future<Result<void>> completeUpload(BookUploadTicket ticket) {
    return _run(() => _dataSource.completeUpload(ticket));
  }

  @override
  Future<void> discardUpload(BookUploadTicket ticket) {
    return _dataSource.discardUpload(ticket);
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
