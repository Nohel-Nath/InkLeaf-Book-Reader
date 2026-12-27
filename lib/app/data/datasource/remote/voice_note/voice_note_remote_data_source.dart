import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';

abstract class VoiceNoteRemoteDataSource {
  Future<List<VoiceNoteEntity>> getVoiceNotes(String bookId);

  /// Uploads the recording at `note.localPath`, then saves the note.
  Future<VoiceNoteEntity> addVoiceNote({
    required String bookId,
    required VoiceNoteEntity note,
  });

  Future<void> removeVoiceNote(VoiceNoteEntity note);

  /// Saves where the pin of the note [id] sits on its page.
  Future<void> moveVoiceNote(String id, {required double x, required double y});

  Future<String> createSignedUrl(String audioPath);
}
