import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/review/review_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and decides sharing requests. Only an admin can do this: the
/// database rules (is_admin) refuse anyone else, whatever the app does.
class ReviewRemoteDataSourceImpl implements ReviewRemoteDataSource {
  final SupabaseClient _client;

  ReviewRemoteDataSourceImpl(this._client);

  @override
  Future<List<ReviewRequestEntity>> getPendingRequests() {
    return _guard('getPendingRequests', () async {
      _requireUserId();
      final rows = await _client
          .from('books')
          .select(
            'id, owner_id, title, kind, description, page_count, '
            'file_size, submitted_at, author, edition, publisher, '
            'publication_year',
          )
          .eq('source', 'user')
          .eq('visibility', 'in_review')
          .order('submitted_at', ascending: true);
      if (rows.isEmpty) return const [];

      final names = await _loadNames({
        for (final row in rows) row['owner_id'] as String,
      });
      return [
        for (final row in rows)
          ReviewRequestEntity(
            bookId: row['id'] as String,
            title: row['title'] as String,
            kind: row['kind'] as String? ?? 'notes',
            description: row['description'] as String?,
            pageCount: (row['page_count'] as num?)?.toInt(),
            fileSizeBytes: (row['file_size'] as num?)?.toInt(),
            submittedAt: DateTime.tryParse('${row['submitted_at'] ?? ''}'),
            sharerName: names[row['owner_id'] as String],
            author: row['author'] as String?,
            edition: row['edition'] as String?,
            publisher: row['publisher'] as String?,
            publicationYear: (row['publication_year'] as num?)?.toInt(),
          ),
      ];
    });
  }

  @override
  Future<int> getLiveNotesCount() {
    return _guard('getLiveNotesCount', () async {
      // The count is worked out by the database; limit(1) keeps the reply
      // from carrying every book.
      final response = await _client
          .from('books')
          .select('id')
          .eq('source', 'user')
          .eq('visibility', 'public')
          .eq('status', 'ready')
          .limit(1)
          .count(CountOption.exact);
      return response.count;
    });
  }

  /// Sharer names live in `profiles`. A failure there must not hide the
  /// requests, so they just show without a name.
  Future<Map<String, String>> _loadNames(Set<String> ownerIds) async {
    try {
      final rows = await _client
          .from('profiles')
          .select('id, name')
          .inFilter('id', ownerIds.toList());
      return {
        for (final row in rows)
          if ((row['name'] as String?)?.trim().isNotEmpty == true)
            row['id'] as String: (row['name'] as String).trim(),
      };
    } on Exception catch (e) {
      debugPrint('[Review] could not load the sharer names: $e');
      return const {};
    }
  }

  @override
  Future<void> approve(String bookId) {
    return _guard('approve', () async {
      final userId = _requireUserId();
      await _decide(bookId, {
        'visibility': 'public',
        'published_at': DateTime.now().toUtc().toIso8601String(),
        'reviewed_by': userId,
        'reject_reason': null,
      });
    });
  }

  @override
  Future<void> closeAsClassic(String bookId, {required String classicBookId}) {
    return _guard('closeAsClassic', () async {
      final userId = _requireUserId();
      // The reader's book stays private and otherwise unchanged. Only its
      // review is closed, and it remembers the classic made from it.
      await _decide(bookId, {
        'visibility': 'private',
        'reviewed_by': userId,
        'reject_reason': null,
        'classic_book_id': classicBookId,
      });
    });
  }

  @override
  Future<void> reject(String bookId, {required String reason}) {
    return _guard('reject', () async {
      final userId = _requireUserId();
      await _decide(bookId, {
        'visibility': 'private',
        'reviewed_by': userId,
        'reject_reason': reason,
      });
    });
  }

  /// Applies a decision to a book that is still waiting. If it is not (the
  /// owner or another admin got there first), nothing changes and it is
  /// reported as not found.
  Future<void> _decide(String bookId, Map<String, dynamic> changes) async {
    final row = await _client
        .from('books')
        .update(changes)
        .eq('id', bookId)
        .eq('source', 'user')
        .eq('visibility', 'in_review')
        .select('id')
        .maybeSingle();
    if (row == null) {
      throw const BookFailure(BookFailureType.notFound);
    }
  }

  String _requireUserId() {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const BookFailure(BookFailureType.notSignedIn);
    return id;
  }

  /// Runs [run] and turns Supabase and network errors into [BookFailure].
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Review] $action: start');
    try {
      return await run();
    } on BookFailure catch (e) {
      debugPrint('[Review] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Review] $action: PostgrestException code=${e.code} '
        'message=${e.message}',
      );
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
      debugPrint('[Review] $action: SocketException ${e.message}');
      throw const BookFailure(BookFailureType.network);
    } on TimeoutException {
      throw const BookFailure(BookFailureType.network);
    } on Exception catch (e) {
      debugPrint('[Review] $action: unexpected ${e.runtimeType}: $e');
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
