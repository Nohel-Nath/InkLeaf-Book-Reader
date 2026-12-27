import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/resend_otp_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_otp_use_case.dart';
import 'package:inkleaf/app/presentation/base/otp_view_model.dart';

class VerifyEmailViewModel extends OtpViewModel {
  final VerifyOtpUseCase _verifyOtp = getIt<VerifyOtpUseCase>();
  final ResendOtpUseCase _resendOtp = getIt<ResendOtpUseCase>();

  @override
  Future<Result<void>> checkCode({
    required String email,
    required String code,
  }) {
    return _verifyOtp(email: email, token: code);
  }

  @override
  Future<Result<void>> sendCode({required String email}) {
    return _resendOtp(email: email);
  }
}
