import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/bookmark_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/bookmark/bookmark_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookmarkRemoteDataSourceImpl implements BookmarkRemoteDataSource {
  final SupabaseClient _client;

  BookmarkRemoteDataSourceImpl(this._client);

  static const String _columns = 'id, page, label, created_at';

  /// All of the reader's bookmarks in the book, in one request, the one made
  /// last first.
  @override
  Future<List<BookmarkEntity>> getBookmarks(String bookId) {
    return _guard('getBookmarks', () async {
      final userId = _requireUserId();
      final rows = await _client
          .from('bookmarks')
          .select(_columns)
          .eq('user_id', userId)
          .eq('book_id', bookId)
          .order('created_at', ascending: false);
      return rows.map(_toEntity).toList();
    });
  }

  /// The database refuses a second bookmark on the same page, and a book the
  /// reader may not read; both come back as a [BookmarkFailure].
  @override
  Future<BookmarkEntity> addBookmark({
    required String bookId,
    required int page,
    String? label,
  }) {
    return _guard('addBookmark', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('bookmarks')
          .insert({
            'user_id': userId,
            'book_id': bookId,
            'page': page,
            'label': label,
          })
          .select(_columns)
          .single();
      return _toEntity(row);
    });
  }

  /// Deletes the bookmark and checks it is gone. Like Storage, the database
  /// answers "nothing deleted" when a rule blocks the delete, so a row that is
  /// still there afterwards is reported rather than taken for a success.
  @override
  Future<void> removeBookmark(String id) {
    return _guard('removeBookmark', () async {
      final userId = _requireUserId();
      final deleted = await _client
          .from('bookmarks')
          .delete()
          .eq('id', id)
          .eq('user_id', userId)
          .select('id')
          .maybeSingle();
      if (deleted != null) return;

      final stillThere = await _client
          .from('bookmarks')
          .select('id')
          .eq('id', id)
          .maybeSingle();
      if (stillThere != null) {
        throw const BookmarkFailure(BookmarkFailureType.notAllowed);
      }
    });
  }

  BookmarkEntity _toEntity(Map<String, dynamic> row) {
    return BookmarkEntity(
      id: row['id'] as String,
      page: (row['page'] as num).toInt(),
      label: row['label'] as String?,
      createdAt: DateTime.tryParse('${row['created_at']}')?.toLocal(),
    );
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const BookmarkFailure(BookmarkFailureType.notSignedIn);
    }
    return user.id;
  }

  /// Runs [run] and turns Supabase and network errors into [BookmarkFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Bookmarks] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Bookmarks] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on BookmarkFailure catch (e) {
      debugPrint('[Bookmarks] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Bookmarks] $action: PostgrestException after '
        '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
        'details=${e.details}',
      );
      // 23505 is "unique violation": the page already has a bookmark.
      if (e.code == '23505') {
        throw const BookmarkFailure(BookmarkFailureType.alreadyBookmarked);
      }
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const BookmarkFailure(BookmarkFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw BookmarkFailure(
        status != null && status >= 500
            ? BookmarkFailureType.serverError
            : BookmarkFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Bookmarks] $action: SocketException ${e.message}');
      throw const BookmarkFailure(BookmarkFailureType.network);
    } on TimeoutException {
      debugPrint('[Bookmarks] $action: timed out');
      throw const BookmarkFailure(BookmarkFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Bookmarks] $action: unexpected ${e.runtimeType}: $e\n$st');
      // A failed connection can surface as a ClientException from the http
      // package, which is not imported here, so recognise it by its text.
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw BookmarkFailure(
        isConnectionProblem
            ? BookmarkFailureType.network
            : BookmarkFailureType.unknown,
      );
    }
  }
}
