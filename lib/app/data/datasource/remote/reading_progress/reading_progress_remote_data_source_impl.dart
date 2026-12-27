import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/reading_progress/reading_progress_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReadingProgressRemoteDataSourceImpl
    implements ReadingProgressRemoteDataSource {
  final SupabaseClient _client;

  ReadingProgressRemoteDataSourceImpl(this._client);

  static const String _columns =
      'last_page, total_pages, page_offset, zoom, is_finished';

  @override
  Future<ReadingProgressEntity?> getProgress(String bookId) async {
    final userId = _requireUserId();
    final row = await _client
        .from('reading_progress')
        .select(_columns)
        .eq('user_id', userId)
        .eq('book_id', bookId)
        .maybeSingle();
    if (row == null) return null;
    return ReadingProgressEntity(
      lastPage: (row['last_page'] as num).toInt(),
      totalPages: (row['total_pages'] as num?)?.toInt(),
      pageOffset: (row['page_offset'] as num).toDouble(),
      // Stored as a factor (1 is 100%), used here in percent.
      zoomPercent: ((row['zoom'] as num).toDouble() * 100).round(),
      isFinished: row['is_finished'] == true,
    );
  }

  /// One row per reader and book: the first save inserts it, later saves
  /// replace it (the database sets updated_at).
  @override
  Future<void> saveProgress(
      String bookId,
      ReadingProgressEntity progress,
      ) async {
    final userId = _requireUserId();
    await _client.from('reading_progress').upsert(
      {
        'user_id': userId,
        'book_id': bookId,
        'last_page': progress.lastPage,
        'total_pages': progress.totalPages,
        'page_offset': progress.pageOffset,
        'zoom': progress.zoomPercent / 100,
        'is_finished': progress.isFinished,
      },
      onConflict: 'user_id,book_id',
    );
    debugPrint('[Progress] saved page ${progress.lastPage} of $bookId');
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const ReaderFailure(ReaderFailureType.notSignedIn);
    }
    return user.id;
  }
}