import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Records voice notes to a file in the phone's temporary folder.
///
/// Voice notes are small on purpose: mono AAC at 64 kbps is about 0.5 MB a
/// minute, so the 5 minute limit stays under 3 MB.
class VoiceRecorderService {
  final AudioRecorder _recorder = AudioRecorder();

  /// The longest a voice note can be.
  static const Duration maxDuration = Duration(minutes: 5);

  static const RecordConfig _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 44100,
    numChannels: 1,
  );

  /// Asks for the microphone if that has not been decided yet. Returns false
  /// when the reader refused it.
  Future<bool> ensurePermission() async {
    final allowed = await _recorder.hasPermission();
    debugPrint('[Voice] microphone allowed: $allowed');
    return allowed;
  }

  /// Opens the phone's settings for this app, where a refused microphone can
  /// be turned on (Android and iOS only ask once).
  Future<void> openSettings() => openAppSettings();

  /// Starts recording and returns the file it writes to.
  Future<String> start() async {
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}${Platform.pathSeparator}'
        'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(_config, path: path);
    return path;
  }

  /// How loud the voice is now, from 0 (silence) to 1, about ten times a
  /// second while recording.
  Stream<double> levels() {
    return _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .map((amplitude) {
      // Decibels run from -160 (silence) to 0; speech sits above about -45.
      return ((amplitude.current + 50) / 50).clamp(0.0, 1.0).toDouble();
    });
  }

  /// Stops and returns the finished file, or null if nothing was recorded.
  Future<String?> stop() => _recorder.stop();

  /// Stops and throws the recording away.
  Future<void> cancel() => _recorder.cancel();

  Future<bool> get isRecording => _recorder.isRecording();
}
