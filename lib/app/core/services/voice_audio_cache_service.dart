import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The phone's cache folder for voice note recordings: `voice/<note id>.m4a`,
/// next to the cached books. Only the audio lives here.
class VoiceAudioCacheService {
  Directory? _directory;

  Future<Directory> _voiceDirectory() async {
    final existing = _directory;
    if (existing != null) return existing;
    final base = await getApplicationCacheDirectory();
    final directory = Directory('${base.path}${Platform.pathSeparator}voice');
    await directory.create(recursive: true);
    return _directory = directory;
  }

  /// Where the finished recording of [noteId] is (or will be) stored.
  Future<File> fileFor(String noteId) async {
    final directory = await _voiceDirectory();
    return File('${directory.path}${Platform.pathSeparator}$noteId.m4a');
  }

  /// Where the recording is written while it is still downloading. It gets
  /// its real name only when complete, so a half-finished file is never played.
  Future<File> partFileFor(String noteId) async {
    final directory = await _voiceDirectory();
    return File('${directory.path}${Platform.pathSeparator}$noteId.m4a.part');
  }

  /// Whether a usable copy of the recording is cached.
  Future<bool> isCached(String noteId) async {
    final file = await fileFor(noteId);
    return await file.exists() && await file.length() > 0;
  }

  /// Moves a freshly uploaded [recording] into the cache, so playing it needs
  /// no download.
  Future<void> adopt(String noteId, File recording) async {
    final target = await fileFor(noteId);
    if (await target.exists()) await target.delete();
    await recording.copy(target.path);
    try {
      await recording.delete();
    } on FileSystemException {
      // The temporary copy is cleared by the system sooner or later.
    }
  }

  /// Removes every cached file, for when the account is deleted.
  Future<void> clear() async {
    try {
      final directory = await _voiceDirectory();
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException {
      // Nothing more can be done; the system clears the cache eventually.
    }
    _directory = null;
  }

  /// Removes the cached recording and any unfinished download of [noteId].
  Future<void> delete(String noteId) async {
    for (final file in [await fileFor(noteId), await partFileFor(noteId)]) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // Nothing more can be done; the system clears the cache eventually.
      }
    }
  }
}
