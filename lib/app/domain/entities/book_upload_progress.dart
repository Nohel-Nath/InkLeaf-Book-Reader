/// The steps an upload goes through, in order. [failed] and [cancelled] can
/// happen at any point.
enum BookUploadStage {
  /// Creating the book's record.
  creating,

  /// Sending the PDF to storage.
  uploading,

  /// The file is stored. A PDF needs no conversion.
  uploaded,

  /// Making the book ready to open.
  finishing,

  ready,
  failed,
  cancelled,
}

/// Where an upload has got to.
class BookUploadProgress {
  final BookUploadStage stage;
  final String? bookId;

  /// Why the upload failed. Only set when [stage] is [BookUploadStage.failed].
  final Exception? failure;

  /// The stage the upload was in when it failed.
  final BookUploadStage? failedDuring;

  const BookUploadProgress(this.stage, {this.bookId})
      : failure = null,
        failedDuring = null;

  const BookUploadProgress.failed(
    Exception this.failure, {
    required BookUploadStage during,
    this.bookId,
  })  : stage = BookUploadStage.failed,
        failedDuring = during;

  /// Still going: not finished, failed or cancelled.
  bool get isActive =>
      stage != BookUploadStage.ready &&
      stage != BookUploadStage.failed &&
      stage != BookUploadStage.cancelled;
}
