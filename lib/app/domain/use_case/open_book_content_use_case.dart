import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/domain/entities/book_content_progress.dart';
import 'package:inkleaf/app/domain/entities/book_file_progress.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';
import 'package:inkleaf/app/domain/repository/book_file_repository.dart';
import 'package:inkleaf/app/domain/repository/reader_repository.dart';

/// Gets a book's content ready to read: checks the reader may open it, then
/// gets its PDF onto the phone (from the cache or by downloading it).
///
/// Access is checked on every open. If the book was deleted or is no longer
/// readable, any cached copy is deleted too.
///
/// A Protected book stops at the locked stage, before its file is touched,
/// until the caller opens it again with [isUnlocked] set (after the reader's
/// password was verified).
class OpenBookContentUseCase {
  final ReaderRepository _books;
  final BookFileRepository _files;

  const OpenBookContentUseCase(this._books, this._files);

  Stream<BookContentProgress> call(
    String bookId, {
    bool isUnlocked = false,
  }) async* {
    yield const BookContentProgress(BookContentStage.loadingBook);

    final found = await _books.getReadableBook(bookId);
    if (found case Error(:final error)) {
      if (error is ReaderFailure &&
          error.type == ReaderFailureType.notAvailable) {
        await _files.deleteLocalFile(bookId);
      }
      yield BookContentProgress.failed(error);
      return;
    }
    final book = (found as Ok<ReaderBook>).value;

    if (book.isProtected && !isUnlocked) {
      yield BookContentProgress.locked(book);
      return;
    }

    await for (final file in _files.ensureLocalFile(book)) {
      switch (file.stage) {
        case BookFileStage.checking:
          break;
        case BookFileStage.downloading:
          yield BookContentProgress(
            BookContentStage.downloading,
            book: book,
            receivedBytes: file.receivedBytes,
            totalBytes: file.totalBytes,
          );
        case BookFileStage.ready:
          yield BookContentProgress.ready(book, file.localPath!);
          return;
        case BookFileStage.failed:
          yield BookContentProgress.failed(file.failure!, book: book);
          return;
      }
    }
  }
}