import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

/// Checks the password typed by the signed-in reader against their account
/// through Supabase. Succeeds only when the password is correct.
class VerifyPasswordUseCase {
  final AuthRepository _repository;

  const VerifyPasswordUseCase(this._repository);

  Future<Result<void>> call(String password) {
    return _repository.verifyPassword(password: password);
  }
}
