import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/explore/explore_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExploreRemoteDataSourceImpl implements ExploreRemoteDataSource {
  final SupabaseClient _client;

  ExploreRemoteDataSourceImpl(this._client);

  /// Most items loaded at once.
  static const int _limit = 300;

  @override
  Future<List<ExploreItemEntity>> getItems() {
    return _guard('getItems', () async {
      if (_client.auth.currentUser == null) {
        throw const BookFailure(BookFailureType.notSignedIn);
      }
      final rows = await _client
          .from('books')
          .select(
            'id, owner_id, title, author, first_published, edition, source, '
            'kind, '
            'page_count, reader_count, published_at',
          )
          .eq('visibility', 'public')
          .eq('status', 'ready')
          .order('published_at', ascending: false)
          .limit(_limit);
      if (rows.isEmpty) return const [];

      final names = await _loadNames({
        for (final row in rows)
          if (row['source'] == 'user') row['owner_id'] as String,
      });
      final progress = await _loadProgress([
        for (final row in rows) row['id'] as String,
      ]);

      return [
        for (final row in rows)
          _toItem(row, names, progress[row['id'] as String]),
      ];
    });
  }

  ExploreItemEntity _toItem(
    Map<String, dynamic> row,
    Map<String, String> names,
    Map<String, dynamic>? progress,
  ) {
    final isClassic = row['source'] == 'classic';
    return ExploreItemEntity(
      id: row['id'] as String,
      title: row['title'] as String,
      isClassic: isClassic,
      kind: row['kind'] as String? ?? 'book',
      author: row['author'] as String?,
      firstPublished: (row['first_published'] as num?)?.toInt(),
      edition: row['edition'] as String?,
      sharerName: isClassic ? null : names[row['owner_id'] as String],
      pageCount: ((row['page_count'] ?? progress?['total_pages']) as num?)
          ?.toInt(),
      readerCount: (row['reader_count'] as num?)?.toInt() ?? 0,
      publishedAt: DateTime.tryParse('${row['published_at'] ?? ''}'),
      currentPage: (progress?['last_page'] as num?)?.toInt(),
      isFinished: progress?['is_finished'] == true,
    );
  }

  /// Sharer names live in `profiles`. A failure there must not hide the
  /// items, so they just show without a name.
  Future<Map<String, String>> _loadNames(Set<String> ownerIds) async {
    if (ownerIds.isEmpty) return const {};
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
      debugPrint('[Explore] could not load the sharer names: $e');
      return const {};
    }
  }

  /// The reader's own progress. Progress is a separate table, so a failure
  /// loading it must not hide the items: they show as not started.
  Future<Map<String, Map<String, dynamic>>> _loadProgress(
    List<String> bookIds,
  ) async {
    try {
      final rows = await _client
          .from('reading_progress')
          .select('book_id, last_page, total_pages, is_finished')
          .inFilter('book_id', bookIds);
      return {for (final row in rows) row['book_id'] as String: row};
    } on Exception catch (e) {
      debugPrint('[Explore] could not load reading progress: $e');
      return const {};
    }
  }

  /// Runs [run] and turns Supabase and network errors into [BookFailure].
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Explore] $action: start');
    try {
      return await run();
    } on BookFailure catch (e) {
      debugPrint('[Explore] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Explore] $action: PostgrestException code=${e.code} '
        'message=${e.message}',
      );
      final status = int.tryParse(e.code ?? '');
      throw BookFailure(
        status != null && status >= 500
            ? BookFailureType.serverError
            : BookFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Explore] $action: SocketException ${e.message}');
      throw const BookFailure(BookFailureType.network);
    } on TimeoutException {
      throw const BookFailure(BookFailureType.network);
    } on Exception catch (e) {
      debugPrint('[Explore] $action: unexpected ${e.runtimeType}: $e');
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
