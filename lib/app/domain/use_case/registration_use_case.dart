import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class RegistrationUseCase {
  final AuthRepository _repository;

  const RegistrationUseCase(this._repository);

  Future<Result<void>> call({
    required String email,
    required String password,
  }) {
    return _repository.register(email: email, password: password);
  }
}
