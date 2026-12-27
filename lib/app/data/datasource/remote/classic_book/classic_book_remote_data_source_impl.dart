import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/classic_book/classic_book_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClassicBookRemoteDataSourceImpl implements ClassicBookRemoteDataSource {
  final SupabaseClient _client;

  ClassicBookRemoteDataSourceImpl(this._client);

  /// Private bucket holding books at {owner id}/{book id}.pdf.
  static const String _bucket = 'books';

  /// Publishing takes three steps, and the book only becomes visible to
  /// readers in the last one:
  ///
  /// 1. add a private "processing" row (the database works out its file path),
  /// 2. upload the PDF to that path,
  /// 3. mark the row public and ready.
  ///
  /// If step 2 or 3 fails, the row and the file are removed again.
  @override
  Future<ClassicBookEntity> addClassicBook(ClassicBookDraft draft) {
    return _guard('addClassicBook', () async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const ClassicBookFailure(ClassicBookFailureType.notSignedIn);
      }

      // A reader's submitted book is copied, not moved: the original file
      // and book are left exactly as they were.
      final copyFrom = draft.copyFromBookId;
      String? sourcePath;
      String? sourceCoverPath;
      var fileSize = draft.fileSizeBytes;
      if (copyFrom != null) {
        final source = await _client
            .from('books')
            .select('file_path, file_size, cover_path')
            .eq('id', copyFrom)
            .maybeSingle();
        sourcePath = source?['file_path'] as String?;
        sourceCoverPath = source?['cover_path'] as String?;
        if (sourcePath == null) {
          throw const ClassicBookFailure(ClassicBookFailureType.notFound);
        }
        fileSize = (source?['file_size'] as num?)?.toInt() ?? fileSize;
      }

      final created = await _client
          .from('books')
          .insert({
            'owner_id': userId,
            'title': draft.title,
            'author': draft.author,
            'first_published': draft.firstPublished,
            'source': 'classic',
            'kind': 'book',
            'free_reason': draft.freeReason.value,
            'edition': draft.edition,
            'publisher': draft.publisher,
            'publication_year': draft.publicationYear,
            'original_format': 'pdf',
            'file_size': fileSize > 0 ? fileSize : null,
            'visibility': 'private',
            'status': 'processing',
          })
          .select('id, file_path')
          .single();
      final bookId = created['id'] as String;
      final filePath = created['file_path'] as String;

      try {
        if (sourcePath != null) {
          await _client.storage.from(_bucket).copy(sourcePath, filePath);
        } else {
          await _client.storage.from(_bucket).upload(
                filePath,
                File(draft.filePath),
                fileOptions: const FileOptions(contentType: 'application/pdf'),
              );
        }

        // select() makes Supabase return the saved row. If none came back,
        // nothing was published, and that must not be reported as success.
        final published = await _client
            .from('books')
            .update({
              'visibility': 'public',
              'status': 'ready',
              'published_at': DateTime.now().toUtc().toIso8601String(),
              'reviewed_by': userId,
            })
            .eq('id', bookId)
            .select('id')
            .maybeSingle();
        if (published == null) {
          throw const ClassicBookFailure(ClassicBookFailureType.notAllowed);
        }
      } catch (_) {
        await _undo(bookId: bookId, filePath: filePath);
        rethrow;
      }

      // The classic looks like the reader's book, so it starts with the same
      // cover. The classic is already published, so a failure only means it
      // has no cover on the server for now.
      if (sourceCoverPath != null) {
        await _copyCover(sourceCoverPath, userId, bookId);
      }

      return ClassicBookEntity(
        id: bookId,
        title: draft.title,
        author: draft.author,
        firstPublished: draft.firstPublished,
        freeReason: draft.freeReason,
        edition: draft.edition,
        fileSizeBytes: fileSize > 0 ? fileSize : null,
      );
    });
  }

  @override
  Future<int> getLiveClassicCount() {
    return _guard('getLiveClassicCount', () async {
      // The count is worked out by the database; limit(1) keeps the reply
      // from carrying every book.
      final response = await _client
          .from('books')
          .select('id')
          .eq('source', 'classic')
          .eq('visibility', 'public')
          .limit(1)
          .count(CountOption.exact);
      return response.count;
    });
  }

  @override
  Future<List<ClassicBookEntity>> getClassicBooks() {
    return _guard('getClassicBooks', () async {
      final rows = await _client
          .from('books')
          .select(_columns)
          .eq('source', 'classic')
          .order('created_at', ascending: false);
      return rows.map(_toEntity).toList();
    });
  }

  @override
  Future<ClassicBookEntity> updateClassicBook(ClassicBookUpdate update) {
    return _guard('updateClassicBook', () async {
      // select() makes Supabase return the saved row. If none came back, the
      // book is gone (or the rules refused), and that must not look like a
      // success.
      final row = await _client
          .from('books')
          .update({
            'title': update.title,
            'author': update.author,
            'first_published': update.firstPublished,
            'free_reason': update.freeReason.value,
          })
          .eq('id', update.id)
          .eq('source', 'classic')
          .select(_columns)
          .maybeSingle();
      if (row == null) {
        throw const ClassicBookFailure(ClassicBookFailureType.notFound);
      }
      return _toEntity(row);
    });
  }

  /// Deletes the PDF from Storage and the row from the books table, and
  /// reports success only when both are really gone.
  ///
  /// The file goes first. If it cannot be removed, nothing has changed and
  /// the admin can simply try again. If the row then fails to delete, the
  /// file is already gone, and trying again finishes the job (removing a
  /// file that no longer exists is not an error).
  @override
  Future<void> deleteClassicBook(String id) {
    return _guard('deleteClassicBook', () async {
      final row = await _client
          .from('books')
          .select('file_path')
          .eq('id', id)
          .eq('source', 'classic')
          .maybeSingle();
      if (row == null) {
        throw const ClassicBookFailure(ClassicBookFailureType.notFound);
      }

      final filePath = row['file_path'] as String?;
      if (filePath != null) await _removeFile(filePath);
      if (filePath != null) await _removeCover(filePath);
      await _removeRow(id);
    });
  }

  /// Copies the cover at [fromPath] to the new classic [bookId], which the
  /// admin owns, and records it on the book. Best effort.
  Future<void> _copyCover(String fromPath, String userId, String bookId) async {
    try {
      final covers = _client.storage.from('covers');
      await covers.copy(fromPath, '$userId/$bookId.png');
      await _client.rpc<void>('set_book_cover', params: {'p_book_id': bookId});
    } catch (error) {
      debugPrint('[ClassicBook] could not copy the cover: $error');
    }
  }

  /// Removes the cover that goes with the PDF at [filePath]. Best effort: a
  /// cover left behind does no harm, and must not stop the book going.
  Future<void> _removeCover(String filePath) async {
    try {
      await _client.storage
          .from('covers')
          .remove([filePath.replaceFirst(RegExp(r'\.pdf$'), '.png')]);
    } catch (error) {
      debugPrint('[ClassicBook] could not remove the cover: $error');
    }
  }

  /// Removes [filePath] from the bucket and checks that it is gone. Storage
  /// answers "nothing deleted" instead of an error when a rule blocks the
  /// delete, so the file is looked up again afterwards.
  Future<void> _removeFile(String filePath) async {
    final files = _client.storage.from(_bucket);
    await files.remove([filePath]);
    if (await files.exists(filePath)) {
      debugPrint('[ClassicBook] $filePath is still in the bucket');
      throw const ClassicBookFailure(ClassicBookFailureType.fileNotDeleted);
    }
  }

  /// Deletes the books row and checks that it is gone. Like Storage, the
  /// database answers "nothing deleted" when a rule blocks the delete.
  Future<void> _removeRow(String id) async {
    final deleted = await _client
        .from('books')
        .delete()
        .eq('id', id)
        .eq('source', 'classic')
        .select('id')
        .maybeSingle();
    if (deleted != null) return;

    final stillThere =
        await _client.from('books').select('id').eq('id', id).maybeSingle();
    if (stillThere != null) {
      throw const ClassicBookFailure(ClassicBookFailureType.notAllowed);
    }
  }

  static const String _columns =
      'id, title, author, first_published, free_reason, edition, file_size, '
      'page_count, visibility, status';

  ClassicBookEntity _toEntity(Map<String, dynamic> row) {
    return ClassicBookEntity(
      id: row['id'] as String,
      title: row['title'] as String,
      author: (row['author'] as String?) ?? '',
      firstPublished: (row['first_published'] as num?)?.toInt() ?? 0,
      freeReason: FreeReason.fromValue(row['free_reason'] as String?),
      edition: row['edition'] as String?,
      fileSizeBytes: (row['file_size'] as num?)?.toInt(),
      pageCount: (row['page_count'] as num?)?.toInt(),
      isLive: row['visibility'] == 'public' && row['status'] == 'ready',
    );
  }

  /// Removes what a failed publish left behind. Each step is tried on its
  /// own and its failure is only logged, so the original error is not lost.
  Future<void> _undo({required String bookId, required String filePath}) async {
    try {
      await _client.storage.from(_bucket).remove([filePath]);
    } catch (e) {
      debugPrint('[ClassicBook] could not remove $filePath: $e');
    }
    try {
      await _client.from('books').delete().eq('id', bookId);
    } catch (e) {
      debugPrint('[ClassicBook] could not remove row $bookId: $e');
    }
  }

  /// Runs [run] and turns Supabase and network errors into
  /// [ClassicBookFailure], logging what really happened for debugging.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[ClassicBook] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint(
          '[ClassicBook] $action: ok in ${watch.elapsedMilliseconds} ms',);
      return result;
    } on ClassicBookFailure catch (e) {
      debugPrint('[ClassicBook] $action: failed with ${e.type}');
      rethrow;
    } on StorageException catch (e) {
      debugPrint(
        '[ClassicBook] $action: StorageException after '
        '${watch.elapsedMilliseconds} ms status=${e.statusCode} '
        'error=${e.error} message=${e.message}',
      );
      final text = e.message.toLowerCase();
      if (e.statusCode == '413' || text.contains('exceeded the maximum')) {
        throw const ClassicBookFailure(ClassicBookFailureType.fileTooLarge);
      }
      if (text.contains('mime type')) {
        throw const ClassicBookFailure(ClassicBookFailureType.invalidFile);
      }
      if (e.statusCode == '401' ||
          e.statusCode == '403' ||
          text.contains('row-level security')) {
        throw const ClassicBookFailure(ClassicBookFailureType.notAllowed);
      }
      final status = int.tryParse(e.statusCode ?? '');
      throw ClassicBookFailure(
        status != null && status >= 500
            ? ClassicBookFailureType.serverError
            : ClassicBookFailureType.unknown,
      );
    } on PostgrestException catch (e) {
      debugPrint(
        '[ClassicBook] $action: PostgrestException after '
        '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
        'details=${e.details}',
      );
      // 42501 is "insufficient privilege": the row-level security rules said no.
      if (e.code == '42501') {
        throw const ClassicBookFailure(ClassicBookFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw ClassicBookFailure(
        status != null && status >= 500
            ? ClassicBookFailureType.serverError
            : ClassicBookFailureType.unknown,
      );
    } on FileSystemException catch (e) {
      debugPrint('[ClassicBook] $action: FileSystemException ${e.message}');
      throw const ClassicBookFailure(ClassicBookFailureType.invalidFile);
    } on SocketException catch (e) {
      debugPrint('[ClassicBook] $action: SocketException ${e.message}');
      throw const ClassicBookFailure(ClassicBookFailureType.network);
    } on TimeoutException {
      debugPrint('[ClassicBook] $action: timed out');
      throw const ClassicBookFailure(ClassicBookFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[ClassicBook] $action: unexpected ${e.runtimeType}: $e\n$st');
      // A failed connection can surface as a ClientException from the http
      // package, which is not imported here, so recognise it by its text.
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw ClassicBookFailure(
        isConnectionProblem
            ? ClassicBookFailureType.network
            : ClassicBookFailureType.unknown,
      );
    }
  }
}
