import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/log_out_use_case.dart';
import 'package:inkleaf/app/domain/use_case/reset_password_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

class SetNewPasswordViewModel extends ViewModel {
  final ResetPasswordUseCase _resetPassword = getIt<ResetPasswordUseCase>();
  final LogOutUseCase _logOut = getIt<LogOutUseCase>();

  late final MutableState<String?> passwordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> confirmPasswordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isLoading =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under a field.
  String? errorMessage;

  bool validate({required String password, required String confirmPassword}) {
    passwordError.value = Validators.newPassword(password);
    confirmPasswordError.value = passwordError.value == null
        ? Validators.confirmPassword(password, confirmPassword)
        : null;
    return passwordError.value == null && confirmPasswordError.value == null;
  }

  /// Returns true when the new password was saved.
  Future<bool> save({required String newPassword}) async {
    isLoading.value = true;
    errorMessage = null;
    try {
      final result = await _resetPassword(newPassword: newPassword);
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          if (error is AuthFailure &&
              (error.type == AuthFailureType.samePassword ||
                  error.type == AuthFailureType.weakPassword)) {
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

  /// Verifying the reset code signed the user in. If they leave without
  /// choosing a password, end that session so an emailed code alone does not
  /// keep them logged in.
  Future<void> endResetSession() async {
    await _logOut();
  }
}
