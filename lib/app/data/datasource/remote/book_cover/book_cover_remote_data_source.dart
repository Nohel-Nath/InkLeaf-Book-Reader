import 'dart:typed_data';

abstract class BookCoverRemoteDataSource {
  Future<void> upload(String bookId, Uint8List png);

  Future<Uint8List?> download(String bookId);

  /// Whether the book already has a cover on the server.
  Future<bool> hasCover(String bookId);
}
