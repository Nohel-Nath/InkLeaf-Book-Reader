import 'package:inkleaf/app/core/exceptions/bookmark_failure.dart';

/// The message to show for any error coming back from a bookmark.
String bookmarkErrorMessage(Object error) {
  if (error is! BookmarkFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case BookmarkFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case BookmarkFailureType.notAllowed:
      return "You can't bookmark this book.";
    case BookmarkFailureType.alreadyBookmarked:
      return 'This page is already bookmarked.';
    case BookmarkFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case BookmarkFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case BookmarkFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
