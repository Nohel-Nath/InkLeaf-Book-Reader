import 'package:inkleaf/app/core/exceptions/book_failure.dart';

/// The message to show for any error coming back from loading or uploading
/// books.
String bookErrorMessage(Object error) {
  if (error is! BookFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case BookFailureType.invalidTitle:
    case BookFailureType.invalidDetails:
    case BookFailureType.invalidFile:
      return error.message ?? 'Please check the details and try again.';
    case BookFailureType.fileTooLarge:
      return 'That file is larger than 50 MB. Please choose a smaller one.';
    case BookFailureType.notAllowed:
      return 'You are not allowed to add this book. Please log in again.';
    case BookFailureType.notFound:
      return 'That book could not be found. It may already have been deleted.';
    case BookFailureType.fileNotDeleted:
      return 'The book file could not be deleted, so nothing was changed. '
          'Please try again.';
    case BookFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case BookFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case BookFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case BookFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
