import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:smart_book_reader/smart_book_reader.dart';

/// The one player for voice notes, shared by the Reader and the Marks screen
/// so a note keeps playing when the reader turns pages or opens Marks.
class VoicePlaybackService {
  final AudioPlayer _player = AudioPlayer();

  /// The speeds the player offers.
  static const List<double> speeds = [1, 1.5, 2];

  /// Which note is loaded (playing or paused), or null. A recording being
  /// previewed before it is saved is called "draft".
  final MutableState<String?> currentId =
      MutableState<String?>(initialValue: null);

  final MutableState<bool> isPlaying = MutableState<bool>(initialValue: false);

  /// True while the recording is being opened.
  final MutableState<bool> isLoading = MutableState<bool>(initialValue: false);

  final MutableState<Duration> position =
      MutableState<Duration>(initialValue: Duration.zero);

  final MutableState<Duration> duration =
      MutableState<Duration>(initialValue: Duration.zero);

  final MutableState<double> speed = MutableState<double>(initialValue: 1);

  VoicePlaybackService() {
    _player.playerStateStream.listen(_onPlayerState);
    _player.positionStream.listen((value) => position.value = value);
    _player.durationStream.listen((value) {
      if (value != null) duration.value = value;
    });
  }

  void _onPlayerState(PlayerState state) {
    final completed = state.processingState == ProcessingState.completed;
    isPlaying.value = state.playing && !completed;
    isLoading.value = state.processingState == ProcessingState.loading ||
        state.processingState == ProcessingState.buffering;
    if (completed && state.playing) {
      // At the end: rest at the start, ready to be played again. Only done
      // while still marked as playing, so the pause below cannot trigger it
      // a second time.
      unawaited(_player.pause());
      unawaited(_player.seek(Duration.zero));
    }
  }

  /// Loads the recording at [path] as [id] and plays it from the start.
  Future<void> play(String id, String path) async {
    currentId.value = id;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    try {
      final length = await _player.setFilePath(path);
      if (length != null) duration.value = length;
      await _player.setSpeed(speed.value);
      unawaited(_player.play());
    } catch (error) {
      debugPrint('[Voice] could not play $id: $error');
      await stop();
      rethrow;
    }
  }

  /// Pauses the loaded recording, or plays it on.
  Future<void> toggle() async {
    if (currentId.value == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
  }

  /// Jumps to [to] in the loaded recording.
  Future<void> seek(Duration to) async {
    if (currentId.value == null) return;
    final total = duration.value;
    final clamped = to < Duration.zero
        ? Duration.zero
        : (total > Duration.zero && to > total ? total : to);
    position.value = clamped;
    await _player.seek(clamped);
  }

  /// Plays faster or slower from now on, for every recording.
  Future<void> setSpeed(double value) async {
    speed.value = value;
    await _player.setSpeed(value);
  }

  /// Stops and forgets the loaded recording.
  Future<void> stop() async {
    await _player.stop();
    currentId.value = null;
    isPlaying.value = false;
    isLoading.value = false;
    position.value = Duration.zero;
    duration.value = Duration.zero;
  }
}
