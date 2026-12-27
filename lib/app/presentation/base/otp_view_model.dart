import 'dart:async';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';

/// Shared logic for the two 6-digit code screens (verify email and reset
/// code): checking the code, resending it, and the resend countdown.
abstract class OtpViewModel extends ViewModel {
  /// Seconds the user must wait before asking for another code.
  static const int resendDelaySeconds = 120;

  late final MutableState<int> secondsLeft =
      createMutableState<int>(initialValue: resendDelaySeconds);

  late final MutableState<bool> isLoading =
      createMutableState<bool>(initialValue: false);

  late final MutableState<String?> errorMessage =
      createMutableState<String?>(initialValue: null);

  /// True while a new code is being requested.
  late final MutableState<bool> isResending =
      createMutableState<bool>(initialValue: false);

  Timer? _timer;

  /// Checks [code] for [email].
  Future<Result<void>> checkCode({
    required String email,
    required String code,
  });

  /// Asks the server to send a new code to [email].
  Future<Result<void>> sendCode({required String email});

  void startTimer() {
    _timer?.cancel();
    secondsLeft.value = resendDelaySeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsLeft.value > 0) {
        secondsLeft.value--;
      }
      if (secondsLeft.value <= 0) timer.cancel();
    });
  }

  /// Returns true when the code was accepted.
  Future<bool> verify({required String email, required String code}) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await checkCode(email: email, code: code);
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          errorMessage.value = authErrorMessage(error);
          return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  void clearError() {
    errorMessage.value = null;
  }

  /// Asks for a new code. Ignored while one is already on its way: every new
  /// code cancels the previous one, so a second tap would invalidate the
  /// email that is about to arrive.
  Future<void> resend({required String email}) async {
    if (secondsLeft.value > 0 || isResending.value) return;
    isResending.value = true;
    errorMessage.value = null;
    try {
      final result = await sendCode(email: email);
      switch (result) {
        case Ok():
          startTimer();
        case Error(:final error):
          errorMessage.value = authErrorMessage(error);
      }
    } finally {
      isResending.value = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
