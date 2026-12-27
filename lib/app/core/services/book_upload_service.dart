import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/core/model/upload_session.dart';
import 'package:inkleaf/app/core/services/book_cache_service.dart';
import 'package:inkleaf/app/core/services/book_cover_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/domain/entities/upload_cancellation.dart';
import 'package:inkleaf/app/domain/use_case/upload_book_use_case.dart';

/// Runs the book upload for the whole app, so it carries on when the reader
/// leaves the Uploading screen and goes back to Home. Screens watch
/// [session] to show how far it has got.
class BookUploadService {
  /// The upload now running, or the last one that finished. Null before any
  /// upload has been started.
  final MutableState<UploadSession?> session =
      MutableState<UploadSession?>(initialValue: null);

  UploadCancellation? _cancellation;

  /// Which upload is current. Reports from an upload that was cancelled are
  /// ignored, so they cannot overwrite a newer one.
  int _run = 0;

  /// Whether an upload is still going.
  bool get isBusy => session.value?.progress.isActive ?? false;

  /// Starts uploading [draft]. Returns false, starting nothing, if another
  /// upload is still going.
  bool start(BookUploadDraft draft) {
    if (isBusy) return false;
    _begin(draft);
    return true;
  }

  /// Starts the last upload again, after it failed.
  void retry() {
    final current = session.value;
    if (current == null || isBusy) return;
    _begin(current.draft);
  }

  /// Stops the upload now. The record and file it had already created are
  /// removed in the background, once the step it is in has finished.
  void cancel() {
    final current = session.value;
    if (current == null || !current.progress.isActive) return;
    _cancellation?.cancel();
    _run++;
    session.value = UploadSession(
      current.draft,
      const BookUploadProgress(BookUploadStage.cancelled),
    );
  }

  void _begin(BookUploadDraft draft) {
    final run = ++_run;
    final cancellation = _cancellation = UploadCancellation();
    session.value = UploadSession(
      draft,
      const BookUploadProgress(BookUploadStage.creating),
    );

    getIt<UploadBookUseCase>()(draft, cancellation: cancellation).listen(
      (progress) async {
        if (run != _run) return;
        final bookId = progress.bookId;
        if (progress.stage == BookUploadStage.ready &&
            bookId != null &&
            getIt.isRegistered<BookCoverService>()) {
          // The cover is page 1 of the PDF, saved on the server so every
          // reader sees it. It must run before the file is moved to the
          // cache below.
          await getIt<BookCoverService>().publish(bookId, draft.filePath);
          if (run != _run) return;
        }
        if (progress.stage == BookUploadStage.ready &&
            draft.seedReaderCache &&
            bookId != null) {
          // Before the book is announced as ready, so the Reader finds the
          // file in its cache and does not download it again.
          await getIt<BookCacheService>().adoptFile(bookId, draft.filePath);
          if (run != _run) return;
        }
        session.value = UploadSession(draft, progress);
      },
      onError: (Object error) {
        if (run != _run) return;
        session.value = UploadSession(
          draft,
          BookUploadProgress.failed(
            error is Exception
                ? error
                : const BookFailure(BookFailureType.unknown),
            during: session.value?.progress.stage ?? BookUploadStage.creating,
          ),
        );
      },
    );
  }
}
