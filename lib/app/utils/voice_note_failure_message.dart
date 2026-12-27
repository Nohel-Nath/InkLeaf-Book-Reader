import 'package:inkleaf/app/core/exceptions/voice_note_failure.dart';

/// The message to show for any error coming back from a voice note.
String voiceNoteErrorMessage(Object error) {
  if (error is! VoiceNoteFailure) {
    return 'Something went wrong. Please try again.';
  }
  switch (error.type) {
    case VoiceNoteFailureType.notSignedIn:
      return 'Your session has ended. Please log in again.';
    case VoiceNoteFailureType.notAllowed:
      return "You can't add a voice note to this book.";
    case VoiceNoteFailureType.invalid:
      return 'That recording could not be saved.';
    case VoiceNoteFailureType.tooMany:
      return 'This book has the most voice notes it can hold. '
          'Delete one to add another.';
    case VoiceNoteFailureType.noRecording:
      return 'The recording was lost. Please record it again.';
    case VoiceNoteFailureType.notAvailable:
      return 'This voice note is no longer available.';
    case VoiceNoteFailureType.downloadFailed:
      return 'The voice note could not be loaded. Please try again.';
    case VoiceNoteFailureType.diskFull:
      return 'Your phone is out of space for this voice note.';
    case VoiceNoteFailureType.network:
      return 'No internet connection. Please check it and try again.';
    case VoiceNoteFailureType.serverError:
      return 'Our server had a problem. Please try again in a moment.';
    case VoiceNoteFailureType.unknown:
      return 'Something went wrong. Please try again.';
  }
}
