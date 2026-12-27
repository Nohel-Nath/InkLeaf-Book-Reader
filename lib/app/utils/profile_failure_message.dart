import 'package:inkleaf/app/core/exceptions/profile_failure.dart';

/// The message to show for any error coming back from the profile use cases.
String profileErrorMessage(Object error) {
  if (error is! ProfileFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case ProfileFailureType.invalidName:
      return error.message ?? 'Please enter a valid name.';
    case ProfileFailureType.invalidImage:
      return 'That image could not be used. Please choose another one.';
    case ProfileFailureType.imageTooLarge:
      return 'That image is too large. Please choose a smaller one.';
    case ProfileFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case ProfileFailureType.profileNotFound:
      return 'We could not find your profile. Please log out and log in again.';
    case ProfileFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case ProfileFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case ProfileFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
