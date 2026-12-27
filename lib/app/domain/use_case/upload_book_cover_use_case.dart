import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';

/// Saves the cover of a book the reader (or the admin) has just added.
class UploadBookCoverUseCase {
  final BookCoverRepository _repository;

  const UploadBookCoverUseCase(this._repository);

  Future<Result<void>> call(String bookId, Uint8List png) {
    return _repository.upload(bookId, png);
  }
}
