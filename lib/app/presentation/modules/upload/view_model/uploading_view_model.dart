import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/core/model/upload_session.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/presentation/modules/upload/model/upload_step.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';
import 'package:inkleaf/app/utils/file_size_format.dart';

class UploadingViewModel extends ViewModel {
  final BookUploadService _uploads = getIt<BookUploadService>();

  /// The upload being shown. It lives in [BookUploadService], so it carries
  /// on when this screen is closed.
  DataState<UploadSession?> get session => _uploads.session;

  void cancel() => _uploads.cancel();

  void retry() => _uploads.retry();

  /// The stage the checklist should show: for a failed upload, the stage it
  /// failed in.
  BookUploadStage _stageOf(BookUploadProgress progress) {
    return switch (progress.stage) {
      BookUploadStage.failed =>
        progress.failedDuring ?? BookUploadStage.creating,
      BookUploadStage.cancelled => BookUploadStage.creating,
      final stage => stage,
    };
  }

  bool isFailed(UploadSession session) =>
      session.progress.stage == BookUploadStage.failed;

  bool isReady(UploadSession session) =>
      session.progress.stage == BookUploadStage.ready;

  /// The upload failed because there is no connection (as opposed to a
  /// refused file or a server problem).
  bool isOffline(UploadSession session) {
    final failure = session.progress.failure;
    return isFailed(session) &&
        failure is BookFailure &&
        failure.type == BookFailureType.network;
  }

  /// How much of the whole upload is done, from 0 to 1.
  double progressOf(UploadSession session) {
    return switch (_stageOf(session.progress)) {
      BookUploadStage.creating => 0.05,
      BookUploadStage.uploading => 0.25,
      BookUploadStage.uploaded => 0.55,
      BookUploadStage.finishing => 0.8,
      BookUploadStage.ready => 1.0,
      _ => 0.0,
    };
  }

  int percentOf(UploadSession session) => (progressOf(session) * 100).round();

  /// The words next to the percentage.
  String labelOf(UploadSession session) {
    if (isFailed(session)) return 'Upload failed';
    return switch (_stageOf(session.progress)) {
      BookUploadStage.creating => 'Getting ready',
      BookUploadStage.uploading => 'Uploading file',
      BookUploadStage.uploaded => 'Checking the file',
      BookUploadStage.finishing => 'Reading pages',
      BookUploadStage.ready => 'Ready to read',
      _ => '',
    };
  }

  /// The title as the reader typed it, tidied up.
  String titleOf(UploadSession session) =>
      session.draft.title.trim().replaceAll(RegExp(r'\s+'), ' ');

  (Color, Color) coverColorsOf(UploadSession session) =>
      coverColorsFor(titleOf(session));

  /// The message to show under the checklist when the upload failed.
  String failureMessageOf(UploadSession session) {
    final failure = session.progress.failure;
    return failure == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(failure);
  }

  /// The five lines of the checklist, each done, in progress, failed or still
  /// to come.
  List<UploadStep> stepsOf(UploadSession session) {
    final failed = isFailed(session);
    final stage = _stageOf(session.progress);
    final size = formatFileSize(session.draft.fileSizeBytes);

    final stored = stage == BookUploadStage.uploaded ||
        stage == BookUploadStage.finishing ||
        stage == BookUploadStage.ready;
    final finishing = stage == BookUploadStage.finishing;
    final ready = stage == BookUploadStage.ready;

    return [
      UploadStep(
        title: 'File uploaded',
        caption: stored
            ? '$size sent to your library'
            : 'Sending $size to your library',
        status: stored
            ? UploadStepStatus.done
            : failed
                ? UploadStepStatus.failed
                : UploadStepStatus.active,
      ),
      UploadStep(
        title: 'Converted to PDF',
        caption: stored ? "Not needed, it's already a PDF" : null,
        status: stored ? UploadStepStatus.done : UploadStepStatus.pending,
        pendingIcon: StrokeIcons.file,
      ),
      UploadStep(
        title: 'Reading pages',
        caption: ready || finishing
            ? 'So you can search it and ask AI about it'
            : null,
        status: ready
            ? UploadStepStatus.done
            : finishing
                ? (failed ? UploadStepStatus.failed : UploadStepStatus.active)
                : UploadStepStatus.pending,
        pendingIcon: StrokeIcons.file,
      ),
      UploadStep(
        title: 'Making the cover',
        status: ready ? UploadStepStatus.done : UploadStepStatus.pending,
        pendingIcon: StrokeIcons.book,
      ),
      UploadStep(
        title: 'Ready to read',
        status: ready ? UploadStepStatus.done : UploadStepStatus.pending,
        pendingIcon: StrokeIcons.openBook,
      ),
    ];
  }
}
