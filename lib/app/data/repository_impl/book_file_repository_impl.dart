import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/core/services/book_cache_service.dart';
import 'package:inkleaf/app/core/services/book_download_service.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_file_progress.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';
import 'package:inkleaf/app/domain/repository/book_file_repository.dart';

class BookFileRepositoryImpl implements BookFileRepository {
  final ReaderRemoteDataSource _remote;
  final BookCacheService _cache;
  final BookDownloadService _download;

  BookFileRepositoryImpl(this._remote, this._cache, this._download);

  @override
  Stream<BookFileProgress> ensureLocalFile(ReaderBook book) async* {
    try {
      yield const BookFileProgress.checking();

      final target = await _cache.fileFor(book.id);
      if (await _cache.isCached(book.id, expectedSize: book.fileSizeBytes)) {
        yield BookFileProgress.ready(target.path);
        return;
      }

      final url = await _remote.createSignedUrl(book.filePath);
      final part = await _cache.partFileFor(book.id);
      await for (final (received, total)
      in _download.download(url: Uri.parse(url), target: part)) {
        yield BookFileProgress.downloading(
          received,
          total ?? book.fileSizeBytes,
        );
      }

      // Only a complete download gets the real name.
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      yield BookFileProgress.ready(target.path);
    } on Exception catch (e) {
      yield BookFileProgress.failed(_toFailure(e));
    }
  }

  @override
  Future<void> deleteLocalFile(String bookId) => _cache.delete(bookId);

  ReaderFailure _toFailure(Exception error) {
    if (error is ReaderFailure) return error;
    if (error is DownloadStatusException) {
      final refused = error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 404;
      return ReaderFailure(
        refused
            ? ReaderFailureType.notAvailable
            : ReaderFailureType.downloadFailed,
      );
    }
    if (error is SocketException ||
        error is http.ClientException ||
        error is TimeoutException) {
      return const ReaderFailure(ReaderFailureType.network);
    }
    if (error is FileSystemException) {
      // 28 (ENOSPC) on Android and iOS, 112 (ERROR_DISK_FULL) on Windows.
      final code = error.osError?.errorCode;
      return ReaderFailure(
        code == 28 || code == 112
            ? ReaderFailureType.diskFull
            : ReaderFailureType.downloadFailed,
      );
    }
    if (error is HttpException) {
      return const ReaderFailure(ReaderFailureType.downloadFailed);
    }
    return const ReaderFailure(ReaderFailureType.unknown);
  }
}