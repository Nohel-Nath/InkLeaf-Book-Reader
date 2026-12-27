import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class VerifyOtpUseCase {
  final AuthRepository _repository;

  const VerifyOtpUseCase(this._repository);

  Future<Result<void>> call({
    required String email,
    required String token,
  }) {
    return _repository.verifyOtp(email: email, token: token);
  }
}
