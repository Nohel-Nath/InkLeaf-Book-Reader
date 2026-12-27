import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

/// Deletes the signed-in reader's account for good, with everything that
/// belongs to it. The caller checks the reader's password first.
class DeleteAccountUseCase extends NoParamUseCase<void> {
  final AuthRepository _repository;

  const DeleteAccountUseCase(this._repository);

  @override
  Future<Result<void>> call() => _repository.deleteAccount();
}
