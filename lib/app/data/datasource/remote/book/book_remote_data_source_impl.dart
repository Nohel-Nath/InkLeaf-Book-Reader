import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/book/book_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookRemoteDataSourceImpl implements BookRemoteDataSource {
  final SupabaseClient _client;

  BookRemoteDataSourceImpl(this._client);

  static const String _columns =
      'id, title, source, visibility, status, page_count, created_at, '
      'reject_reason, classic_book_id';

  /// All of the reader's own books, whatever their status except failed,
  /// newest upload first.
  @override
  Future<List<BookEntity>> getMyBooks() {
    return _guard('getMyBooks', () async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const BookFailure(BookFailureType.notSignedIn);
      }
      final rows = await _client
          .from('books')
          .select(_columns)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .neq('status', 'failed')
          .order('created_at', ascending: false);
      return _withProgress(rows);
    });
  }

  /// Gives the book a new title. Only the reader's own book can be renamed.
  @override
  Future<void> renameBook({required String id, required String title}) {
    return _guard('renameBook', () async {
      final userId = _requireUserId();
      // select() makes Supabase return the saved row. If none came back, the
      // book is gone (or is not the reader's), and that must not look like a
      // success.
      final row = await _client
          .from('books')
          .update({'title': title})
          .eq('id', id)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .select('id')
          .maybeSingle();
      if (row == null) {
        throw const BookFailure(BookFailureType.notFound);
      }
    });
  }

  /// Makes the book Protected, or takes the protection off (back to private).
  /// Only the reader's own book that is private or protected can change.
  @override
  Future<void> setProtected({required String id, required bool isProtected}) {
    return _guard('setProtected', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('books')
          .update({'visibility': isProtected ? 'protected' : 'private'})
          .eq('id', id)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .inFilter('visibility', ['private', 'protected'])
          .select('id')
          .maybeSingle();
      if (row == null) {
        throw const BookFailure(BookFailureType.notFound);
      }
    });
  }

  /// Sends the reader's private book to the admin for review. The book stays
  /// visible only to its owner until the admin approves it.
  @override
  Future<void> submitForReview({
    required String id,
    required String kind,
    required String? description,
    PublishedBookDetails? details,
  }) {
    return _guard('submitForReview', () async {
      final userId = _requireUserId();

      // A published book carries its details for the copyright check. They
      // are saved by a database function, because readers cannot change a
      // book's author directly.
      if (details != null) {
        try {
          await _client.rpc<void>('submit_published_book_for_review', params: {
            'p_book_id': id,
            'p_title': details.title,
            'p_author': details.author,
            'p_edition': details.edition,
            'p_publisher': details.publisher,
            'p_year': details.publicationYear,
            'p_description': description,
          },);
        } on PostgrestException catch (e) {
          // The function raises P0002 when the book is not the reader's, or
          // is no longer private.
          if (e.code == 'P0002') {
            throw const BookFailure(BookFailureType.notFound);
          }
          rethrow;
        }
        return;
      }

      final row = await _client
          .from('books')
          .update({
            'visibility': 'in_review',
            'kind': kind,
            'description': description,
            'submitted_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .eq('visibility', 'private')
          .select('id')
          .maybeSingle();
      if (row == null) {
        throw const BookFailure(BookFailureType.notFound);
      }
    });
  }

  /// Takes the reader's public book out of Explore: it becomes private again.
  @override
  Future<void> stopSharing(String id) {
    return _guard('stopSharing', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('books')
          .update({'visibility': 'private'})
          .eq('id', id)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .eq('visibility', 'public')
          .select('id')
          .maybeSingle();
      if (row == null) {
        throw const BookFailure(BookFailureType.notFound);
      }
    });
  }

  /// Deletes the PDF from Storage and the row from the books table, and
  /// reports success only when both are really gone. The file goes first: if
  /// it cannot be removed nothing has changed and the reader can try again,
  /// and if the row then fails, trying again finishes the job (removing a
  /// file that is already gone is not an error). Deleting the row also
  /// removes the reader's progress, marks, bookmarks and chats for the book.
  @override
  Future<void> deleteBook(String id) {
    return _guard('deleteBook', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('books')
          .select('file_path')
          .eq('id', id)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .maybeSingle();
      if (row == null) {
        throw const BookFailure(BookFailureType.notFound);
      }

      final filePath = row['file_path'] as String?;
      if (filePath != null) await _removeFile(filePath);
      if (filePath != null) await _removeCover(filePath);
      // The database removes the voice note rows with the book, but not their
      // recordings, so those are cleared here.
      await _removeVoiceRecordings(userId, id);
      await _removeRow(id, userId);
    });
  }

  /// Removes the cover that goes with the PDF at [filePath]. Best effort: a
  /// cover left behind does no harm, and must not stop the book going.
  Future<void> _removeCover(String filePath) async {
    try {
      await _client.storage
          .from('covers')
          .remove([filePath.replaceFirst(RegExp(r'\.pdf$'), '.png')]);
    } catch (error) {
      debugPrint('[Books] could not remove the cover: $error');
    }
  }

  /// Removes the owner's voice note recordings of the book. Best effort: a
  /// failure here must not stop the book from being deleted.
  Future<void> _removeVoiceRecordings(String userId, String bookId) async {
    try {
      final files = _client.storage.from('voice-notes');
      final folder = '$userId/$bookId';
      final found = await files.list(path: folder);
      if (found.isEmpty) return;
      await files.remove([for (final file in found) '$folder/${file.name}']);
    } catch (error) {
      debugPrint('[Books] could not clear the voice recordings: $error');
    }
  }

  /// Removes [filePath] from the bucket and checks that it is gone. Storage
  /// answers "nothing deleted" instead of an error when a rule blocks the
  /// delete, so the file is looked up again afterwards.
  Future<void> _removeFile(String filePath) async {
    final files = _client.storage.from('books');
    await files.remove([filePath]);
    if (await files.exists(filePath)) {
      debugPrint('[Books] $filePath is still in the bucket');
      throw const BookFailure(BookFailureType.fileNotDeleted);
    }
  }

  /// Deletes the books row and checks that it is gone. Like Storage, the
  /// database answers "nothing deleted" when a rule blocks the delete.
  Future<void> _removeRow(String id, String userId) async {
    final deleted = await _client
        .from('books')
        .delete()
        .eq('id', id)
        .eq('owner_id', userId)
        .eq('source', 'user')
        .select('id')
        .maybeSingle();
    if (deleted != null) return;

    final stillThere = await _client
        .from('books')
        .select('id')
        .eq('id', id)
        .maybeSingle();
    if (stillThere != null) {
      throw const BookFailure(BookFailureType.notAllowed);
    }
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const BookFailure(BookFailureType.notSignedIn);
    }
    return userId;
  }

  /// The reader's own uploads and notes (not the classics the admin added
  /// from this same account), newest first. A book whose upload failed is
  /// left out, since Home has no way to show it.
  @override
  Future<List<BookEntity>> getMyRecentBooks({required int limit}) {
    return _guard('getMyRecentBooks', () async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const BookFailure(BookFailureType.notSignedIn);
      }
      final rows = await _client
          .from('books')
          .select(_columns)
          .eq('owner_id', userId)
          .eq('source', 'user')
          .neq('status', 'failed')
          .order('created_at', ascending: false)
          .limit(limit);
      return _withProgress(rows);
    });
  }

  /// The classics that are live in Explore, in the order the admin added
  /// them, newest first.
  @override
  Future<List<BookEntity>> getRecentClassicBooks({required int limit}) {
    return _guard('getRecentClassicBooks', () async {
      final rows = await _client
          .from('books')
          .select(_columns)
          .eq('source', 'classic')
          .eq('visibility', 'public')
          .eq('status', 'ready')
          .order('published_at', ascending: false)
          .limit(limit);
      return _withProgress(rows);
    });
  }

  /// Turns [rows] into books and adds this reader's progress in each one.
  /// Progress is a separate table, so a failure loading it must not hide the
  /// books: they are shown as not started instead.
  Future<List<BookEntity>> _withProgress(
    List<Map<String, dynamic>> rows,
  ) async {
    if (rows.isEmpty) return const [];
    final progress = await _loadProgress([
      for (final row in rows) row['id'] as String,
    ]);
    return [
      for (final row in rows) _toEntity(row, progress[row['id'] as String]),
    ];
  }

  Future<Map<String, Map<String, dynamic>>> _loadProgress(
    List<String> bookIds,
  ) async {
    try {
      final rows = await _client
          .from('reading_progress')
          .select('book_id, last_page, total_pages, is_finished, updated_at')
          .inFilter('book_id', bookIds);
      return {for (final row in rows) row['book_id'] as String: row};
    } on Exception catch (e) {
      debugPrint('[Books] could not load reading progress: $e');
      return const {};
    }
  }

  BookEntity _toEntity(
    Map<String, dynamic> row,
    Map<String, dynamic>? progress,
  ) {
    return BookEntity(
      id: row['id'] as String,
      title: row['title'] as String,
      visibility: BookVisibility.fromValue(row['visibility'] as String?),
      isClassic: row['source'] == 'classic',
      isProcessing: row['status'] == 'processing',
      pageCount: ((row['page_count'] ?? progress?['total_pages']) as num?)
          ?.toInt(),
      currentPage: (progress?['last_page'] as num?)?.toInt(),
      isFinished: progress?['is_finished'] == true,
      createdAt: DateTime.tryParse('${row['created_at'] ?? ''}'),
      lastReadAt: DateTime.tryParse('${progress?['updated_at'] ?? ''}'),
      rejectReason: row['reject_reason'] as String?,
      isAddedAsClassic: row['classic_book_id'] != null,
    );
  }

  /// Runs [run] and turns Supabase and network errors into [BookFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Books] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Books] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on BookFailure catch (e) {
      debugPrint('[Books] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Books] $action: PostgrestException after '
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
    } on SocketException catch (e) {
      debugPrint('[Books] $action: SocketException ${e.message}');
      throw const BookFailure(BookFailureType.network);
    } on TimeoutException {
      debugPrint('[Books] $action: timed out');
      throw const BookFailure(BookFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Books] $action: unexpected ${e.runtimeType}: $e\n$st');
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
