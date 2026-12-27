import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';

abstract class VoiceNoteRepository {
  /// All of the signed-in reader's voice notes in [bookId], in one request.
  Future<Result<List<VoiceNoteEntity>>> getVoiceNotes(String bookId);

  /// Uploads the recording at `note.localPath` and saves the note. Returns it
  /// as saved, and keeps the recording in the phone's cache so it plays at
  /// once.
  Future<Result<VoiceNoteEntity>> addVoiceNote({
    required String bookId,
    required VoiceNoteEntity note,
  });

  /// Removes the note and its recording. Removing one that is already gone
  /// succeeds.
  Future<Result<void>> removeVoiceNote(VoiceNoteEntity note);

  /// Saves the new place of the note's pin on its page (0 to 1 across and
  /// down).
  Future<Result<void>> moveVoiceNote(
    VoiceNoteEntity note, {
    required double x,
    required double y,
  });

  /// The path of the recording on the phone: from the cache, or downloaded
  /// first when it is not there.
  Future<Result<String>> getAudioFile(VoiceNoteEntity note);
}
