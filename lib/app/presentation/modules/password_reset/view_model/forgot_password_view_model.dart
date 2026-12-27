import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/send_forgot_password_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

class ForgotPasswordViewModel extends ViewModel {
  final SendForgotPasswordUseCase _sendCode =
      getIt<SendForgotPasswordUseCase>();

  late final MutableState<String?> emailError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isLoading =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under the field.
  String? errorMessage;

  bool validate(String email) {
    emailError.value = Validators.email(email);
    return emailError.value == null;
  }

  /// Returns true when a reset code was emailed.
  Future<bool> sendCode({required String email}) async {
    isLoading.value = true;
    errorMessage = null;
    try {
      final result = await _sendCode(email: email);
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          errorMessage = authErrorMessage(error);
          return false;
      }
    } finally {
      isLoading.value = false;
    }
  }
}
