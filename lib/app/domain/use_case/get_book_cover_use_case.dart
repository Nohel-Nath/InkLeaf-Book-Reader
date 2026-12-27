import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';

/// Fetches the saved cover of a book, so it can be shown before the book is
/// downloaded. The result is null when the book has no cover.
class GetBookCoverUseCase {
  final BookCoverRepository _repository;

  const GetBookCoverUseCase(this._repository);

  Future<Result<Uint8List?>> call(String bookId) {
    return _repository.download(bookId);
  }
}
