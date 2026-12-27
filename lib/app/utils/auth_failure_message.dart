import 'package:inkleaf/app/core/exceptions/auth_failure.dart';

extension AuthFailureMessage on AuthFailure {
  /// A clear, user-facing sentence for this failure.
  String get userMessage {
    switch (type) {
      case AuthFailureType.invalidCredentials:
        return 'Wrong email or password.';
      case AuthFailureType.emailNotConfirmed:
        return 'Please verify your email first.';
      case AuthFailureType.emailAlreadyRegistered:
        return 'An account with this email already exists.';
      case AuthFailureType.invalidOrExpiredCode:
        return 'The code is wrong or has expired.';
      case AuthFailureType.rateLimited:
        return 'Too many attempts. Please wait a moment and try again.';
      case AuthFailureType.samePassword:
        return 'Choose a different password from your current one.';
      case AuthFailureType.weakPassword:
        return 'This password is too weak. Try a longer one.';
      case AuthFailureType.notSignedIn:
        return 'Your session has ended. Please log in again.';
      case AuthFailureType.adminCannotDelete:
        return 'The admin account cannot be deleted from the app.';
      case AuthFailureType.deleteFailed:
        return 'Your account could not be deleted. Please try again.';
      case AuthFailureType.network:
        return 'No internet connection. Please check it and try again.';
      case AuthFailureType.serverError:
        return 'Our server had a problem. Please try again in a moment.';
      case AuthFailureType.unknown:
        return 'Something went wrong. Please try again.';
    }
  }
}

/// The message to show for any error coming back from the auth use cases.
String authErrorMessage(Object error) {
  if (error is AuthFailure) return error.userMessage;
  return const AuthFailure(AuthFailureType.unknown).userMessage;
}
