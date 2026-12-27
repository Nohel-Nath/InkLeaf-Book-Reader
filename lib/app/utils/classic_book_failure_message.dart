import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';

/// The message to show for any error coming back from adding a classic book.
String classicBookErrorMessage(Object error) {
  if (error is! ClassicBookFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case ClassicBookFailureType.invalidTitle:
    case ClassicBookFailureType.invalidAuthor:
    case ClassicBookFailureType.invalidYear:
    case ClassicBookFailureType.invalidEdition:
    case ClassicBookFailureType.invalidPublisher:
    case ClassicBookFailureType.invalidPublicationYear:
    case ClassicBookFailureType.invalidFile:
      return error.message ?? 'Please check the details and try again.';
    case ClassicBookFailureType.fileTooLarge:
      return 'That file is larger than 50 MB. Please choose a smaller one.';
    case ClassicBookFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case ClassicBookFailureType.notAllowed:
      return 'Only an admin account can change classic books.';
    case ClassicBookFailureType.notFound:
      return 'That book could not be found. It may have been deleted.';
    case ClassicBookFailureType.fileNotDeleted:
      return 'The book file could not be deleted, so nothing was changed. '
          'Please try again.';
    case ClassicBookFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case ClassicBookFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case ClassicBookFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
