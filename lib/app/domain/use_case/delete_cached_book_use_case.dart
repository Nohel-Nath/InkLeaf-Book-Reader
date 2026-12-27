import 'package:inkleaf/app/domain/repository/book_file_repository.dart';

/// Removes a book's cached PDF, for example after it turned out to be
/// damaged, so the next open downloads a fresh copy.
class DeleteCachedBookUseCase {
  final BookFileRepository _files;

  const DeleteCachedBookUseCase(this._files);

  Future<void> call(String bookId) => _files.deleteLocalFile(bookId);
}
