import 'package:inkleaf/app/core/exceptions/annotation_failure.dart';

/// The message to show for any error coming back from a mark.
String annotationErrorMessage(Object error) {
  if (error is! AnnotationFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case AnnotationFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case AnnotationFailureType.notAllowed:
      return "You can't mark this book.";
    case AnnotationFailureType.invalid:
      return 'That mark could not be saved.';
    case AnnotationFailureType.network:
      return "A mark wasn't saved. Check your internet connection.";
    case AnnotationFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case AnnotationFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}