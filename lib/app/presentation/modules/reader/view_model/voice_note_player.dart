import 'package:flutter/foundation.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/use_case/get_voice_note_audio_use_case.dart';
import 'package:inkleaf/app/utils/voice_note_failure_message.dart';

/// Plays voice notes for the Reader and the Marks screen: finds the recording
/// (from the cache, or downloaded the first time) and hands it to the shared
/// player.
class VoiceNotePlayer {
  final VoicePlaybackService playback;
  final GetVoiceNoteAudioUseCase _getAudio;

  VoiceNotePlayer(this.playback, this._getAudio);

  /// The note whose recording is being downloaded, or null.
  final MutableState<String?> fetchingId =
      MutableState<String?>(initialValue: null);

  /// Plays [note]; if it is already the loaded one, pauses or resumes it.
  /// Returns a message to show when it cannot be played, or null.
  Future<String?> toggle(VoiceNoteEntity note) async {
    if (playback.currentId.value == note.id) {
      await playback.toggle();
      return null;
    }
    if (fetchingId.value != null) return null;

    fetchingId.value = note.id;
    try {
      final result = await _getAudio(note);
      switch (result) {
        case Ok(:final value):
          await playback.play(note.id, value);
          return null;
        case Error(:final error):
          debugPrint('[Voice] could not get the recording: $error');
          return voiceNoteErrorMessage(error);
      }
    } catch (error) {
      debugPrint('[Voice] could not play the recording: $error');
      return 'This voice note could not be played.';
    } finally {
      fetchingId.value = null;
    }
  }

  /// Loads [note] without playing it, so the player shows it. Used when a
  /// pin is tapped.
  Future<String?> open(VoiceNoteEntity note) async {
    if (playback.currentId.value == note.id) return null;
    return toggle(note);
  }
}
