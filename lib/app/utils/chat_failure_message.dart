import 'package:inkleaf/app/core/exceptions/chat_failure.dart';

/// The message to show for any error coming back from a chat.
String chatErrorMessage(Object error) {
  if (error is! ChatFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case ChatFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case ChatFailureType.notAllowed:
      return "You can't chat about this book.";
    case ChatFailureType.invalid:
      return 'That message could not be sent.';
    case ChatFailureType.noText:
      return "This book has no readable text, so AI can't answer from it.";
    case ChatFailureType.tooLarge:
      return 'This book is too large to send in one go.';
    case ChatFailureType.rateLimited:
      return 'Too many questions right now. Please wait a moment.';
    case ChatFailureType.aiUnavailable:
      return 'The AI is not available right now. Please try again.';
    case ChatFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case ChatFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case ChatFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
