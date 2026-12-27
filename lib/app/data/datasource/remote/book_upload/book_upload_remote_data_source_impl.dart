import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/book_upload/book_upload_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookUploadRemoteDataSourceImpl implements BookUploadRemoteDataSource {
  final SupabaseClient _client;

  BookUploadRemoteDataSourceImpl(this._client);

  /// Private bucket holding books at {owner id}/{book id}.pdf.
  static const String _bucket = 'books';

  /// The record belongs to the signed-in reader (the database rules also
  /// insist on it) and starts private. It stays "processing" until the file
  /// is in storage and [completeUpload] is called. The database works out the
  /// file path from the owner and book ids.
  @override
  Future<BookUploadTicket> createBook(BookUploadDraft draft) {
    return _guard('createBook', () async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const BookFailure(BookFailureType.notSignedIn);
      }
      final row = await _client
          .from('books')
          .insert({
            'owner_id': userId,
            'title': draft.title,
            'source': 'user',
            'kind': 'book',
            'original_format': 'pdf',
            'file_size': draft.fileSizeBytes,
            'visibility': 'private',
            'status': 'processing',
          })
          .select('id, file_path')
          .single();
      return BookUploadTicket(
        bookId: row['id'] as String,
        filePath: row['file_path'] as String,
      );
    });
  }

  @override
  Future<void> uploadFile(BookUploadTicket ticket, BookUploadDraft draft) {
    return _guard('uploadFile', () async {
      await _client.storage.from(_bucket).upload(
            ticket.filePath,
            File(draft.filePath),
            fileOptions: const FileOptions(contentType: 'application/pdf'),
          );
    });
  }

  /// Asks the database to mark the book ready. It checks that the book is
  /// the caller's and that its file really is in storage, which a reader
  /// cannot be trusted to say for themselves.
  @override
  Future<void> completeUpload(BookUploadTicket ticket) {
    return _guard('completeUpload', () async {
      await _client.rpc<void>(
        'complete_book_upload',
        params: {'p_book_id': ticket.bookId},
      );
    });
  }

  @override
  Future<void> discardUpload(BookUploadTicket ticket) async {
    try {
      await _client.storage.from(_bucket).remove([ticket.filePath]);
    } catch (e) {
      debugPrint('[BookUpload] could not remove ${ticket.filePath}: $e');
    }
    try {
      await _client.from('books').delete().eq('id', ticket.bookId);
    } catch (e) {
      debugPrint('[BookUpload] could not remove book ${ticket.bookId}: $e');
    }
  }

  /// Runs [run] and turns Supabase and network errors into [BookFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[BookUpload] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[BookUpload] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on BookFailure catch (e) {
      debugPrint('[BookUpload] $action: failed with ${e.type}');
      rethrow;
    } on StorageException catch (e) {
      debugPrint(
        '[BookUpload] $action: StorageException after '
        '${watch.elapsedMilliseconds} ms status=${e.statusCode} '
        'error=${e.error} message=${e.message}',
      );
      final text = e.message.toLowerCase();
      if (e.statusCode == '413' || text.contains('exceeded the maximum')) {
        throw const BookFailure(BookFailureType.fileTooLarge);
      }
      if (text.contains('mime type')) {
        throw const BookFailure(BookFailureType.invalidFile);
      }
      if (e.statusCode == '401' ||
          e.statusCode == '403' ||
          text.contains('row-level security')) {
        throw const BookFailure(BookFailureType.notAllowed);
      }
      final status = int.tryParse(e.statusCode ?? '');
      throw BookFailure(
        status != null && status >= 500
            ? BookFailureType.serverError
            : BookFailureType.unknown,
      );
    } on PostgrestException catch (e) {
      debugPrint(
        '[BookUpload] $action: PostgrestException after '
        '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
        'details=${e.details}',
      );
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const BookFailure(BookFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw BookFailure(
        status != null && status >= 500
            ? BookFailureType.serverError
            : BookFailureType.unknown,
      );
    } on FileSystemException catch (e) {
      debugPrint('[BookUpload] $action: FileSystemException ${e.message}');
      throw const BookFailure(BookFailureType.invalidFile);
    } on SocketException catch (e) {
      debugPrint('[BookUpload] $action: SocketException ${e.message}');
      throw const BookFailure(BookFailureType.network);
    } on TimeoutException {
      debugPrint('[BookUpload] $action: timed out');
      throw const BookFailure(BookFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[BookUpload] $action: unexpected ${e.runtimeType}: $e\n$st');
      // A failed connection can surface as a ClientException from the http
      // package, which is not imported here, so recognise it by its text.
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw BookFailure(
        isConnectionProblem ? BookFailureType.network : BookFailureType.unknown,
      );
    }
  }
}
