import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/send_forgot_password_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_forgot_password_otp_use_case.dart';
import 'package:inkleaf/app/presentation/base/otp_view_model.dart';

class ResetCodeViewModel extends OtpViewModel {
  final VerifyForgotPasswordOtpUseCase _verifyCode =
      getIt<VerifyForgotPasswordOtpUseCase>();
  final SendForgotPasswordUseCase _sendCode =
      getIt<SendForgotPasswordUseCase>();

  @override
  Future<Result<void>> checkCode({
    required String email,
    required String code,
  }) {
    return _verifyCode(email: email, token: code);
  }

  // A reset code is not a signup code, so "resend" asks for a new reset code.
  @override
  Future<Result<void>> sendCode({required String email}) {
    return _sendCode(email: email);
  }
}
