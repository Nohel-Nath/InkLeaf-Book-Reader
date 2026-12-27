import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repository;

  const LoginUseCase(this._repository);

  Future<Result<void>> call({
    required String email,
    required String password,
  }) {
    return _repository.login(email: email, password: password);
  }
}
