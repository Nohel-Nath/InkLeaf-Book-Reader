import 'package:flutter/material.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/core/services/incoming_pdf_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/use_case/check_session_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/guest_reader_args.dart';
import 'package:inkleaf/app/routes/app_router.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Turns a PDF opened with "Open with" into a book and opens it in the Reader.
///
/// Nothing happens until the splash has finished ([markReady]). A signed-in
/// user's file is uploaded and opened in the Reader. A guest (no session)
/// reads it in the guest Reader, straight from the phone, with nothing
/// uploaded.
class OpenWithHandler {
  OpenWithHandler._();

  static bool _ready = false;

  /// Call once, before [IncomingPdfService.start].
  static void attach() {
    IncomingPdfService().onFileArrived = _dispatch;
  }

  /// The app has left the splash screen and can navigate.
  static void markReady() {
    _ready = true;
    dispatchPending();
  }

  /// Call after a successful login.
  static void dispatchPending() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _dispatch());
  }

  static void _dispatch() {
    final service = IncomingPdfService();
    if (!_ready || !service.hasPending) return;

    // The phone could not copy the file (too large, unreadable).
    final copyProblem = service.takeProblem();
    if (copyProblem != null) {
      _message(copyProblem);
      if (!service.hasPending) return;
    }

    // Not signed in: read the file in place as a guest, without uploading it.
    if (!getIt<CheckSessionUseCase>()()) {
      _openAsGuest(service.takePending()!);
      return;
    }

    final file = service.takePending()!;
    final problem = Validators.pdfFile(
      name: file.name,
      sizeBytes: file.sizeBytes,
    );
    if (problem != null) {
      _message(problem);
      return;
    }

    final started = getIt<BookUploadService>().start(
      BookUploadDraft(
        title: _titleFrom(file.name),
        fileName: file.name,
        filePath: file.path,
        fileSizeBytes: file.sizeBytes,
        seedReaderCache: true,
      ),
    );
    if (!started) {
      _message('Another book is still uploading. Please wait until it is done.');
      return;
    }
    // `extra: true` makes the Uploading screen open the Reader when ready.
    appRouter.pushNamed(AppRoutes.uploading.name, extra: true);
  }

  /// A guest only reads the file, so the upload size limit does not apply.
  /// A file that is not a real PDF is caught by the viewer.
  @visibleForTesting
  static String? guestFileProblem({required String name, required int sizeBytes}) {
    if (!name.toLowerCase().endsWith('.pdf')) {
      return 'Only PDF files can be opened';
    }
    if (sizeBytes <= 0) return 'That file is empty';
    return null;
  }

  static void _openAsGuest(PickedDocument file) {
    final problem = guestFileProblem(name: file.name, sizeBytes: file.sizeBytes);
    if (problem != null) {
      _message(problem);
      return;
    }
    appRouter.pushNamed(
      AppRoutes.guestReader.name,
      extra: GuestReaderArgs(
        document: file,
        leaveToRouteName: AppRoutes.login.name,
      ),
    );
  }

  static String _titleFrom(String fileName) {
    var title = fileName.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '');
    title = title.replaceAll(RegExp(r'[_]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.runes.length > Validators.bookTitleMaxLength) {
      title = String.fromCharCodes(title.runes.take(Validators.bookTitleMaxLength));
    }
    return Validators.bookTitle(title) == null ? title : 'Imported PDF';
  }

  static void _message(String text) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }
}