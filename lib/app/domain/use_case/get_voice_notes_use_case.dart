import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class GetVoiceNotesUseCase {
  final VoiceNoteRepository _repository;

  const GetVoiceNotesUseCase(this._repository);

  Future<Result<List<VoiceNoteEntity>>> call(String bookId) {
    return _repository.getVoiceNotes(bookId);
  }
}
