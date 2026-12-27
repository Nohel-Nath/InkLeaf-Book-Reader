import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/registration_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

class SignupViewModel extends ViewModel {
  final RegistrationUseCase _register = getIt<RegistrationUseCase>();

  late final MutableState<String?> emailError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> passwordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> confirmPasswordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isLoading =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under a field.
  String? errorMessage;

  void clearErrors() {
    emailError.value = null;
    passwordError.value = null;
    confirmPasswordError.value = null;
    errorMessage = null;
  }

  bool validate({
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    emailError.value = Validators.email(email);
    passwordError.value = Validators.newPassword(password);
    confirmPasswordError.value = passwordError.value == null
        ? Validators.confirmPassword(password, confirmPassword)
        : null;
    return emailError.value == null &&
        passwordError.value == null &&
        confirmPasswordError.value == null;
  }

  /// Returns true when the account was created and a code was emailed.
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage = null;
    try {
      final result = await _register(email: email, password: password);
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          if (error is AuthFailure &&
              error.type == AuthFailureType.emailAlreadyRegistered) {
            emailError.value = error.userMessage;
          } else if (error is AuthFailure &&
              error.type == AuthFailureType.weakPassword) {
            passwordError.value = error.userMessage;
          } else {
            errorMessage = authErrorMessage(error);
          }
          return false;
      }
    } finally {
      isLoading.value = false;
    }
  }
}
