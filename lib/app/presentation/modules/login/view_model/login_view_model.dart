import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/login_use_case.dart';
import 'package:inkleaf/app/domain/use_case/resend_otp_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

enum LoginOutcome { success, needsVerification, failed }

class LoginViewModel extends ViewModel {
  final LoginUseCase _login = getIt<LoginUseCase>();
  final ResendOtpUseCase _resendOtp = getIt<ResendOtpUseCase>();

  late final MutableState<String?> emailError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> passwordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isLoading =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under a field (for example
  /// no internet). The screen shows it in a snackbar.
  String? errorMessage;

  void clearErrors() {
    emailError.value = null;
    passwordError.value = null;
    errorMessage = null;
  }

  bool validate({required String email, required String password}) {
    emailError.value = Validators.email(email);
    passwordError.value = Validators.passwordRequired(password);
    return emailError.value == null && passwordError.value == null;
  }

  Future<LoginOutcome> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage = null;
    try {
      final result = await _login(email: email, password: password);
      switch (result) {
        case Ok():
          return LoginOutcome.success;
        case Error(:final error):
          if (error is AuthFailure) {
            switch (error.type) {
              case AuthFailureType.emailNotConfirmed:
                // The account exists but the email was never verified:
                // send a fresh code and let the screen open the code page.
                await _resendOtp(email: email);
                return LoginOutcome.needsVerification;
              case AuthFailureType.invalidCredentials:
                passwordError.value = error.userMessage;
                return LoginOutcome.failed;
              default:
                break;
            }
          }
          errorMessage = authErrorMessage(error);
          return LoginOutcome.failed;
      }
    } finally {
      isLoading.value = false;
    }
  }
}
