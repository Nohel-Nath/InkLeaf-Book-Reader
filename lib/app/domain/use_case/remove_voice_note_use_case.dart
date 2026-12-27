import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class RemoveVoiceNoteUseCase {
  final VoiceNoteRepository _repository;

  const RemoveVoiceNoteUseCase(this._repository);

  Future<Result<void>> call(VoiceNoteEntity note) {
    return _repository.removeVoiceNote(note);
  }
}
