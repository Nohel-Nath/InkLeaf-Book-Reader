import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class MoveVoiceNoteUseCase {
  final VoiceNoteRepository _repository;

  const MoveVoiceNoteUseCase(this._repository);

  Future<Result<void>> call(
    VoiceNoteEntity note, {
    required double x,
    required double y,
  }) {
    return _repository.moveVoiceNote(note, x: x, y: y);
  }
}
