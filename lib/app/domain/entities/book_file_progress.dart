enum BookFileStage { checking, downloading, ready, failed }

/// Where getting the PDF onto the phone has got to.
class BookFileProgress {
  final BookFileStage stage;
  final int receivedBytes;
  final int? totalBytes;

  /// The PDF on this device. Only set when [stage] is [BookFileStage.ready].
  final String? localPath;

  /// Why it failed. Only set when [stage] is [BookFileStage.failed].
  final Exception? failure;

  const BookFileProgress.checking()
      : stage = BookFileStage.checking,
        receivedBytes = 0,
        totalBytes = null,
        localPath = null,
        failure = null;

  const BookFileProgress.downloading(this.receivedBytes, this.totalBytes)
      : stage = BookFileStage.downloading,
        localPath = null,
        failure = null;

  const BookFileProgress.ready(String this.localPath)
      : stage = BookFileStage.ready,
        receivedBytes = 0,
        totalBytes = null,
        failure = null;

  const BookFileProgress.failed(Exception this.failure)
      : stage = BookFileStage.failed,
        receivedBytes = 0,
        totalBytes = null,
        localPath = null;
}