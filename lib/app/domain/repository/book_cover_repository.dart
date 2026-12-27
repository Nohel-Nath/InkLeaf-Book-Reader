import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';

abstract class BookCoverRepository {
  /// Saves [png] (page 1 of the book's PDF) as the cover of the reader's own
  /// book [bookId], so every reader who may see the book sees it.
  Future<Result<void>> upload(String bookId, Uint8List png);

  /// The cover picture of [bookId], or null if the book has none (or the
  /// reader may not see it).
  Future<Result<Uint8List?>> download(String bookId);

  /// Whether the book already has a cover saved on the server.
  Future<Result<bool>> hasCover(String bookId);
}
