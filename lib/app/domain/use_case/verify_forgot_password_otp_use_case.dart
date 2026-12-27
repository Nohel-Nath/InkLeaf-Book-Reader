import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class VerifyForgotPasswordOtpUseCase {
  final AuthRepository _repository;

  const VerifyForgotPasswordOtpUseCase(this._repository);

  Future<Result<void>> call({
    required String email,
    required String token,
  }) {
    return _repository.verifyForgotPasswordOtp(email: email, token: token);
  }
}
