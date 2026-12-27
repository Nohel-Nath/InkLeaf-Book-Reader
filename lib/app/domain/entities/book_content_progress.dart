import 'package:inkleaf/app/domain/entities/reader_book.dart';

/// [locked] means the book is Protected and waits for the reader's password
/// before anything is downloaded or shown.
enum BookContentStage { loadingBook, locked, downloading, ready, failed }

/// Where opening a book's content has got to, from the first check to the
/// PDF being ready on the phone.
class BookContentProgress {
  final BookContentStage stage;

  /// The book, once it has been found.
  final ReaderBook? book;
  final int receivedBytes;
  final int? totalBytes;

  /// The PDF on this device. Only set when [stage] is [BookContentStage.ready].
  final String? localPath;

  /// Why it failed. Only set when [stage] is [BookContentStage.failed].
  final Exception? failure;

  const BookContentProgress(
      this.stage, {
        this.book,
        this.receivedBytes = 0,
        this.totalBytes,
      })  : localPath = null,
        failure = null;

  const BookContentProgress.locked(ReaderBook this.book)
      : stage = BookContentStage.locked,
        receivedBytes = 0,
        totalBytes = null,
        localPath = null,
        failure = null;

  const BookContentProgress.ready(ReaderBook this.book, String this.localPath)
      : stage = BookContentStage.ready,
        receivedBytes = 0,
        totalBytes = null,
        failure = null;

  const BookContentProgress.failed(Exception this.failure, {this.book})
      : stage = BookContentStage.failed,
        receivedBytes = 0,
        totalBytes = null,
        localPath = null;

  /// How much of the download is done (0 to 1), or null if it is unknown.
  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }
}