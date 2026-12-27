import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/core/services/voice_recorder_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';

enum VoiceRecordStage { idle, recording, review }

/// A finished recording, ready to become a voice note.
class VoiceRecordingResult {
  /// The recording on the phone.
  final String path;
  final int durationMs;

  /// About 36 loudness levels, 0 to 100.
  final List<int> waveform;

  /// What the reader called it, or null.
  final String? label;

  const VoiceRecordingResult({
    required this.path,
    required this.durationMs,
    required this.waveform,
    this.label,
  });
}

/// The record sheet: asks for the microphone, records up to five minutes,
/// lets the reader listen to the result, and hands it back.
class VoiceRecordViewModel extends ViewModel {
  /// The name the shared player knows the preview by.
  static const String draftId = 'draft';

  /// How many bars the saved waveform has.
  static const int waveformBars = 36;

  /// How many bars the live waveform shows.
  static const int liveBars = 24;

  /// A recording shorter than this is thrown away as an accidental tap.
  static const int _minMs = 1000;

  final VoiceRecorderService _recorder = getIt<VoiceRecorderService>();

  /// The shared player, used to preview the recording.
  final VoicePlaybackService playback = getIt<VoicePlaybackService>();

  late final MutableState<VoiceRecordStage> stage =
      createMutableState<VoiceRecordStage>(initialValue: VoiceRecordStage.idle);

  /// Whole seconds recorded so far.
  late final MutableState<int> seconds =
      createMutableState<int>(initialValue: 0);

  /// The last few loudness readings, 0 to 1, for the live waveform.
  late final MutableState<List<double>> liveLevels =
      createMutableState<List<double>>(initialValue: const []);

  /// Something the reader should know (microphone refused, too short).
  late final MutableState<String?> message =
      createMutableState<String?>(initialValue: null);

  /// True when the microphone was refused, so the sheet offers the settings.
  late final MutableState<bool> needsSettings =
      createMutableState<bool>(initialValue: false);

  /// The optional name of the note.
  final TextEditingController label = TextEditingController();

  final Stopwatch _watch = Stopwatch();
  final List<double> _samples = [];
  Timer? _timer;
  StreamSubscription<double>? _levelSubscription;
  String? _path;
  List<int> _waveform = const [];
  int _durationMs = 0;
  bool _stopping = false;
  bool _handedOver = false;

  int get durationMs => _durationMs;

  List<int> get waveform => _waveform;

  /// Starts recording, asking for the microphone first.
  Future<void> start() async {
    message.value = null;
    needsSettings.value = false;
    if (!await _recorder.ensurePermission()) {
      message.value = 'Allow the microphone to record voice notes.';
      needsSettings.value = true;
      return;
    }
    // Anything still playing would end up in the recording.
    await playback.stop();
    try {
      _path = await _recorder.start();
    } catch (error) {
      debugPrint('[Voice] could not start recording: $error');
      message.value = 'Recording could not start. Please try again.';
      return;
    }
    _samples.clear();
    liveLevels.value = const [];
    seconds.value = 0;
    _stopping = false;
    _watch
      ..reset()
      ..start();
    stage.value = VoiceRecordStage.recording;
    _levelSubscription = _recorder.levels().listen(_onLevel);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      seconds.value = _watch.elapsed.inSeconds;
      if (_watch.elapsed >= VoiceRecorderService.maxDuration) {
        unawaited(stop());
      }
    });
  }

  void _onLevel(double level) {
    _samples.add(level);
    final live = [...liveLevels.value, level];
    liveLevels.value =
        live.length > liveBars ? live.sublist(live.length - liveBars) : live;
  }

  /// Stops recording and moves to listening to the result.
  Future<void> stop() async {
    if (stage.value != VoiceRecordStage.recording || _stopping) return;
    _stopping = true;
    _timer?.cancel();
    await _levelSubscription?.cancel();
    _watch.stop();

    String? finished;
    try {
      finished = await _recorder.stop();
    } catch (error) {
      debugPrint('[Voice] could not stop recording: $error');
    }
    final elapsed = math.min(
      _watch.elapsedMilliseconds,
      VoiceRecorderService.maxDuration.inMilliseconds,
    );
    if (finished == null || elapsed < _minMs) {
      await _discardFile(finished ?? _path);
      _path = null;
      message.value = 'That was too short. Hold on a little longer.';
      stage.value = VoiceRecordStage.idle;
      seconds.value = 0;
      return;
    }
    _path = finished;
    _durationMs = elapsed;
    _waveform = _shape();
    seconds.value = (elapsed / 1000).round();
    stage.value = VoiceRecordStage.review;
  }

  /// Throws the recording away and goes back to the start.
  Future<void> recordAgain() async {
    if (playback.currentId.value == draftId) await playback.stop();
    await _discardFile(_path);
    _path = null;
    seconds.value = 0;
    message.value = null;
    stage.value = VoiceRecordStage.idle;
  }

  /// Plays or pauses the recording, to listen before saving.
  Future<void> togglePreview() async {
    final path = _path;
    if (path == null) return;
    if (playback.currentId.value == draftId) {
      await playback.toggle();
    } else {
      try {
        await playback.play(draftId, path);
      } catch (_) {
        message.value = 'The recording could not be played.';
      }
    }
  }

  /// Seeks the preview to [fraction] of the recording.
  Future<void> seekPreview(double fraction) async {
    if (playback.currentId.value != draftId) return;
    await playback.seek(
      Duration(milliseconds: (_durationMs * fraction).round()),
    );
  }

  /// The finished recording, or null if there is none. After this the file
  /// belongs to the caller and is not deleted when the sheet closes.
  VoiceRecordingResult? takeResult() {
    final path = _path;
    if (path == null || stage.value != VoiceRecordStage.review) return null;
    _handedOver = true;
    final name = label.text.trim();
    return VoiceRecordingResult(
      path: path,
      durationMs: _durationMs,
      waveform: _waveform,
      label: name.isEmpty ? null : name,
    );
  }

  /// Opens the phone's settings, where the microphone can be allowed.
  Future<void> openSettings() => _recorder.openSettings();

  /// The loudness readings squeezed into [waveformBars] bars, scaled so the
  /// loudest bar is full height and a quiet recording still shows its shape.
  List<int> _shape() {
    if (_samples.isEmpty) return List<int>.filled(waveformBars, 20);
    final loudest = math.max(_samples.reduce(math.max), 0.15);
    final bars = <int>[];
    for (var i = 0; i < waveformBars; i++) {
      final from = (i * _samples.length / waveformBars).floor();
      final to = math.max(
        from + 1,
        ((i + 1) * _samples.length / waveformBars).ceil(),
      );
      var peak = 0.0;
      for (var j = from; j < to && j < _samples.length; j++) {
        peak = math.max(peak, _samples[j]);
      }
      bars.add((peak / loudest * 100).round().clamp(8, 100).toInt());
    }
    return bars;
  }

  Future<void> _discardFile(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The system clears its temporary folder eventually.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_levelSubscription?.cancel());
    if (stage.value == VoiceRecordStage.recording) {
      unawaited(_recorder.cancel());
    }
    if (playback.currentId.value == draftId) unawaited(playback.stop());
    // A recording nobody took is deleted.
    if (!_handedOver) unawaited(_discardFile(_path));
    label.dispose();
    super.dispose();
  }
}
