import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/book_cover/book_cover_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookCoverRemoteDataSourceImpl implements BookCoverRemoteDataSource {
  final SupabaseClient _client;

  BookCoverRemoteDataSourceImpl(this._client);

  /// Private bucket holding covers at {owner id}/{book id}.png.
  static const String _bucket = 'covers';

  /// Puts the PNG in the book owner's folder, then asks the database to record
  /// it on the book. The database decides who may do this (see
  /// book_covers_backfill.sql) and checks that the file really is in storage.
  @override
  Future<void> upload(String bookId, Uint8List png) async {
    if (_client.auth.currentUser == null) {
      throw const BookFailure(BookFailureType.notSignedIn);
    }
    final row = await _client
        .from('books')
        .select('owner_id')
        .eq('id', bookId)
        .maybeSingle();
    final ownerId = row?['owner_id'] as String?;
    if (ownerId == null) throw const BookFailure(BookFailureType.notFound);
    await _client.storage.from(_bucket).uploadBinary(
          '$ownerId/$bookId.png',
          png,
          fileOptions: const FileOptions(
            contentType: 'image/png',
            upsert: true,
          ),
        );
    await _client.rpc<void>('set_book_cover', params: {'p_book_id': bookId});
  }

  @override
  Future<bool> hasCover(String bookId) async {
    final row = await _client
        .from('books')
        .select('cover_path')
        .eq('id', bookId)
        .maybeSingle();
    return row?['cover_path'] != null;
  }

  /// The row says where the cover is. The database rules only let the reader
  /// see the row of a book they may see, and the cover of a private book
  /// stays with its owner and the admin.
  @override
  Future<Uint8List?> download(String bookId) async {
    final row = await _client
        .from('books')
        .select('cover_path')
        .eq('id', bookId)
        .maybeSingle();
    final path = row?['cover_path'] as String?;
    if (path == null) return null;
    try {
      return await _client.storage.from(_bucket).download(path);
    } on StorageException catch (e) {
      debugPrint('[Cover] could not download $path: ${e.message}');
      return null;
    }
  }
}
