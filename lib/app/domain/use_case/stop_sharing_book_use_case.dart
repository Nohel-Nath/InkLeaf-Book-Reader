import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// Takes one of the reader's public books out of Explore. It becomes private.
class StopSharingBookUseCase {
  final BookRepository _repository;

  const StopSharingBookUseCase(this._repository);

  Future<Result<void>> call(String id) => _repository.stopSharing(id);
}
