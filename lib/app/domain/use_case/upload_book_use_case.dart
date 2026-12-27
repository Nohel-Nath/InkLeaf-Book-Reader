import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';
import 'package:inkleaf/app/domain/entities/upload_cancellation.dart';
import 'package:inkleaf/app/domain/repository/book_upload_repository.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Uploads a PDF as a new book for the signed-in reader. The book is private
/// and only the reader can see it.
///
/// It reports each step as it goes, ending in [BookUploadStage.ready],
/// [BookUploadStage.failed] or [BookUploadStage.cancelled]. When an upload
/// fails or is cancelled, the book's record and file are removed again, so
/// nothing half-finished is left on the shelf.
class UploadBookUseCase {
  final BookUploadRepository _repository;

  const UploadBookUseCase(this._repository);

  Stream<BookUploadProgress> call(
    BookUploadDraft draft, {
    UploadCancellation? cancellation,
  }) async* {
    final cancelled = cancellation ?? UploadCancellation();

    final title = draft.title.trim().replaceAll(RegExp(r'\s+'), ' ');
    final problem = _firstProblem(draft, title);
    if (problem != null) {
      yield BookUploadProgress.failed(problem, during: BookUploadStage.creating);
      return;
    }
    final clean = draft.copyWith(title: title);

    yield const BookUploadProgress(BookUploadStage.creating);
    final created = await _repository.createBook(clean);
    if (created case Error(:final error)) {
      yield BookUploadProgress.failed(error, during: BookUploadStage.creating);
      return;
    }
    final ticket = (created as Ok<BookUploadTicket>).value;
    final bookId = ticket.bookId;

    if (cancelled.isCancelled) {
      await _repository.discardUpload(ticket);
      yield BookUploadProgress(BookUploadStage.cancelled, bookId: bookId);
      return;
    }

    yield BookUploadProgress(BookUploadStage.uploading, bookId: bookId);
    final uploaded = await _repository.uploadFile(ticket, clean);
    if (uploaded case Error(:final error)) {
      await _repository.discardUpload(ticket);
      yield BookUploadProgress.failed(
        error,
        during: BookUploadStage.uploading,
        bookId: bookId,
      );
      return;
    }

    if (cancelled.isCancelled) {
      await _repository.discardUpload(ticket);
      yield BookUploadProgress(BookUploadStage.cancelled, bookId: bookId);
      return;
    }

    // A PDF is already in the right format, so there is nothing to convert.
    yield BookUploadProgress(BookUploadStage.uploaded, bookId: bookId);
    yield BookUploadProgress(BookUploadStage.finishing, bookId: bookId);
    final completed = await _repository.completeUpload(ticket);
    if (completed case Error(:final error)) {
      await _repository.discardUpload(ticket);
      yield BookUploadProgress.failed(
        error,
        during: BookUploadStage.finishing,
        bookId: bookId,
      );
      return;
    }

    yield BookUploadProgress(BookUploadStage.ready, bookId: bookId);
  }

  static BookFailure? _firstProblem(BookUploadDraft draft, String title) {
    final fileProblem = Validators.pdfFile(
      name: draft.fileName,
      sizeBytes: draft.fileSizeBytes,
    );
    if (fileProblem != null) {
      return BookFailure(BookFailureType.invalidFile, message: fileProblem);
    }
    final titleProblem = Validators.bookTitle(title);
    if (titleProblem != null) {
      return BookFailure(BookFailureType.invalidTitle, message: titleProblem);
    }
    return null;
  }
}
