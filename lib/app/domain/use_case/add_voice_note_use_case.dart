import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class AddVoiceNoteUseCase {
  final VoiceNoteRepository _repository;

  const AddVoiceNoteUseCase(this._repository);

  Future<Result<VoiceNoteEntity>> call({
    required String bookId,
    required VoiceNoteEntity note,
  }) {
    return _repository.addVoiceNote(bookId: bookId, note: note);
  }
}
