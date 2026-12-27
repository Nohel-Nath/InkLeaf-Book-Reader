import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReaderRemoteDataSourceImpl implements ReaderRemoteDataSource {
  final SupabaseClient _client;

  ReaderRemoteDataSourceImpl(this._client);

  /// Private bucket holding books at {owner id}/{book id}.pdf.
  static const String _bucket = 'books';

  /// The link only has to last until the download starts.
  static const int _signedUrlSeconds = 300;

  /// The database rules decide who may see a book, so a book the reader may
  /// not read simply comes back empty here.
  @override
  Future<ReaderBook> getReadableBook(String id) {
    return _guard('getReadableBook', () async {
      if (_client.auth.currentUser == null) {
        throw const ReaderFailure(ReaderFailureType.notSignedIn);
      }
      final row = await _client
          .from('books')
          .select('id, title, file_path, file_size, status, visibility')
          .eq('id', id)
          .maybeSingle();
      if (row == null ||
          row['status'] != 'ready' ||
          row['file_path'] == null) {
        throw const ReaderFailure(ReaderFailureType.notAvailable);
      }
      return ReaderBook(
        id: row['id'] as String,
        title: row['title'] as String,
        filePath: row['file_path'] as String,
        fileSizeBytes: (row['file_size'] as num?)?.toInt(),
        visibility: BookVisibility.fromValue(row['visibility'] as String?),
      );
    });
  }

  @override
  Future<String> createSignedUrl(String filePath) {
    return _guard('createSignedUrl', () {
      return _client.storage
          .from(_bucket)
          .createSignedUrl(filePath, _signedUrlSeconds);
    });
  }

  /// Runs [run] and turns Supabase and network errors into [ReaderFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Reader] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Reader] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on ReaderFailure catch (e) {
      debugPrint('[Reader] $action: failed with ${e.type}');
      rethrow;
    } on StorageException catch (e) {
      debugPrint(
        '[Reader] $action: StorageException after '
            '${watch.elapsedMilliseconds} ms status=${e.statusCode} '
            'error=${e.error} message=${e.message}',
      );
      final status = e.statusCode;
      if (status == '400' ||
          status == '401' ||
          status == '403' ||
          status == '404') {
        throw const ReaderFailure(ReaderFailureType.notAvailable);
      }
      final code = int.tryParse(status ?? '');
      throw ReaderFailure(
        code != null && code >= 500
            ? ReaderFailureType.serverError
            : ReaderFailureType.unknown,
      );
    } on PostgrestException catch (e) {
      debugPrint(
        '[Reader] $action: PostgrestException after '
            '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
            'details=${e.details}',
      );
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const ReaderFailure(ReaderFailureType.notAvailable);
      }
      final code = int.tryParse(e.code ?? '');
      throw ReaderFailure(
        code != null && code >= 500
            ? ReaderFailureType.serverError
            : ReaderFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Reader] $action: SocketException ${e.message}');
      throw const ReaderFailure(ReaderFailureType.network);
    } on TimeoutException {
      debugPrint('[Reader] $action: timed out');
      throw const ReaderFailure(ReaderFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Reader] $action: unexpected ${e.runtimeType}: $e\n$st');
      // A failed connection can surface as a ClientException from the http
      // package, which is not imported here, so recognise it by its text.
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw ReaderFailure(
        isConnectionProblem
            ? ReaderFailureType.network
            : ReaderFailureType.unknown,
      );
    }
  }
}