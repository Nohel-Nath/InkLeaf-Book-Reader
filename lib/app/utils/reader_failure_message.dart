import 'package:inkleaf/app/core/exceptions/reader_failure.dart';

/// The message to show for any error coming back from opening a book.
String readerErrorMessage(Object error) {
  if (error is! ReaderFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case ReaderFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case ReaderFailureType.notAvailable:
      return "This book isn't available any more. It may have been deleted "
          'or made private.';
    case ReaderFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case ReaderFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case ReaderFailureType.downloadFailed:
      return 'The book could not be downloaded. Please try again.';
    case ReaderFailureType.diskFull:
      return 'There is not enough space on your phone to download this book.';
    case ReaderFailureType.invalidPdf:
      return 'This file could not be opened. It may be damaged or protected '
          'with a password.';
    case ReaderFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}