import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class SendForgotPasswordUseCase {
  final AuthRepository _repository;

  const SendForgotPasswordUseCase(this._repository);

  Future<Result<void>> call({required String email}) {
    return _repository.sendForgotPasswordOtp(email: email);
  }
}
