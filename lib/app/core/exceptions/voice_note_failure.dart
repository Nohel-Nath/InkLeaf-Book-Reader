import 'package:smart_book_reader/smart_book_reader.dart';

enum VoiceNoteFailureType {
  notSignedIn,
  notAllowed,
  invalid,
  tooMany,
  noRecording,
  notAvailable,
  downloadFailed,
  diskFull,
  network,
  serverError,
  unknown,
}

/// A problem loading, saving, removing or playing a voice note, already
/// classified so the presentation layer can pick a clear message without
/// knowing about Supabase or the network.
class VoiceNoteFailure extends BaseException {
  final VoiceNoteFailureType type;

  const VoiceNoteFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'VoiceNoteFailure: $type ${message ?? ''}'.trim();
}
