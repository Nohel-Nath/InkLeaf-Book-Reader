import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/report/report_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and decides reports. Only an admin can: the database rules
/// (is_admin) refuse anyone else, whatever the app does.
class ReportRemoteDataSourceImpl implements ReportRemoteDataSource {
  final SupabaseClient _client;

  ReportRemoteDataSourceImpl(this._client);

  @override
  Future<void> submit({
    required String bookId,
    required String reason,
    required String? details,
  }) {
    return _guard('submit', () async {
      final userId = _requireUserId();
      await _client.from('reports').insert({
        'reporter_id': userId,
        'book_id': bookId,
        'reason': reason,
        'details': details,
      });
    });
  }

  @override
  Future<List<ReportedItemEntity>> getOpenReports() {
    return _guard('getOpenReports', () async {
      _requireUserId();
      final rows = await _client
          .from('reports')
          .select(
            'reporter_id, book_id, reason, details, created_at, '
            'books(title, kind, source, owner_id, page_count)',
          )
          .eq('status', 'open')
          .order('created_at', ascending: false);
      if (rows.isEmpty) return const [];

      final profileIds = <String>{};
      for (final row in rows) {
        profileIds.add(row['reporter_id'] as String);
        final owner = (row['books'] as Map?)?['owner_id'] as String?;
        if (owner != null) profileIds.add(owner);
      }
      final names = await _loadNames(profileIds);

      // Rows are newest first, so the first row of a book is its latest
      // report, and the items come out ordered by it.
      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final row in rows) {
        if (row['books'] is! Map) continue; // the book is gone
        grouped.putIfAbsent(row['book_id'] as String, () => []).add(row);
      }
      return [
        for (final entry in grouped.entries)
          _toItem(entry.key, entry.value, names),
      ];
    });
  }

  ReportedItemEntity _toItem(
    String bookId,
    List<Map<String, dynamic>> rows,
    Map<String, String> names,
  ) {
    final book = rows.first['books'] as Map;
    return ReportedItemEntity(
      bookId: bookId,
      title: book['title'] as String,
      kind: book['kind'] as String? ?? 'book',
      isClassic: book['source'] == 'classic',
      sharerName: names[book['owner_id'] as String?],
      pageCount: (book['page_count'] as num?)?.toInt(),
      reports: [
        for (final row in rows)
          ReportEntryEntity(
            reason: row['reason'] as String,
            details: row['details'] as String?,
            reporterName: names[row['reporter_id'] as String],
            createdAt: DateTime.tryParse('${row['created_at'] ?? ''}'),
          ),
      ],
    );
  }

  /// Names live in `profiles`. A failure there must not hide the reports,
  /// so they just show without names.
  Future<Map<String, String>> _loadNames(Set<String> ids) async {
    try {
      final rows = await _client
          .from('profiles')
          .select('id, name')
          .inFilter('id', ids.toList());
      return {
        for (final row in rows)
          if ((row['name'] as String?)?.trim().isNotEmpty == true)
            row['id'] as String: (row['name'] as String).trim(),
      };
    } on Exception catch (e) {
      debugPrint('[Reports] could not load the names: $e');
      return const {};
    }
  }

  @override
  Future<void> dismiss(String bookId) {
    return _guard('dismiss', () async {
      _requireUserId();
      await _closeReports(bookId, 'dismissed');
    });
  }

  @override
  Future<void> remove(String bookId, {required String reason}) {
    return _guard('remove', () async {
      final userId = _requireUserId();
      // Only a public item has anything to take out of Explore; one that is
      // already private (its owner stopped sharing) just has its reports
      // closed.
      await _client
          .from('books')
          .update({
            'visibility': 'private',
            'reviewed_by': userId,
            'reject_reason': reason,
          })
          .eq('id', bookId)
          .eq('visibility', 'public');
      await _closeReports(bookId, 'removed');
    });
  }

  Future<void> _closeReports(String bookId, String status) async {
    await _client
        .from('reports')
        .update({'status': status})
        .eq('book_id', bookId)
        .eq('status', 'open');
  }

  String _requireUserId() {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const BookFailure(BookFailureType.notSignedIn);
    return id;
  }

  /// Runs [run] and turns Supabase and network errors into [BookFailure].
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Reports] $action: start');
    try {
      return await run();
    } on BookFailure catch (e) {
      debugPrint('[Reports] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Reports] $action: PostgrestException code=${e.code} '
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
      debugPrint('[Reports] $action: SocketException ${e.message}');
      throw const BookFailure(BookFailureType.network);
    } on TimeoutException {
      throw const BookFailure(BookFailureType.network);
    } on Exception catch (e) {
      debugPrint('[Reports] $action: unexpected ${e.runtimeType}: $e');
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
