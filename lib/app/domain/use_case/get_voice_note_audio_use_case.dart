import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class GetVoiceNoteAudioUseCase {
  final VoiceNoteRepository _repository;

  const GetVoiceNoteAudioUseCase(this._repository);

  /// The path of the recording on the phone, downloading it first if needed.
  Future<Result<String>> call(VoiceNoteEntity note) {
    return _repository.getAudioFile(note);
  }
}
