import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/voice_note_failure.dart';
import 'package:inkleaf/app/core/services/book_download_service.dart';
import 'package:inkleaf/app/core/services/voice_audio_cache_service.dart';
import 'package:inkleaf/app/data/datasource/remote/voice_note/voice_note_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';

class VoiceNoteRepositoryImpl implements VoiceNoteRepository {
  final VoiceNoteRemoteDataSource _remote;
  final VoiceAudioCacheService _cache;
  final BookDownloadService _download;

  VoiceNoteRepositoryImpl(this._remote, this._cache, this._download);

  @override
  Future<Result<List<VoiceNoteEntity>>> getVoiceNotes(String bookId) {
    return _run(() => _remote.getVoiceNotes(bookId));
  }

  @override
  Future<Result<VoiceNoteEntity>> addVoiceNote({
    required String bookId,
    required VoiceNoteEntity note,
  }) {
    return _run(() async {
      final saved = await _remote.addVoiceNote(bookId: bookId, note: note);
      // Keep the recording where it can be played from, as the cache does for
      // books. If that fails the note is still saved; it downloads on first
      // play instead.
      final local = note.localPath;
      if (local != null) {
        try {
          await _cache.adopt(note.id, File(local));
        } on Exception catch (e) {
          debugPrint('[VoiceNotes] could not cache the new recording: $e');
        }
      }
      return saved;
    });
  }

  @override
  Future<Result<void>> removeVoiceNote(VoiceNoteEntity note) {
    return _run(() async {
      // A note that never reached the server has only the phone to clean.
      if (note.audioPath.isNotEmpty) await _remote.removeVoiceNote(note);
      await _cache.delete(note.id);
      final local = note.localPath;
      if (local != null) {
        try {
          final file = File(local);
          if (await file.exists()) await file.delete();
        } on FileSystemException {
          // The system clears its temporary folder eventually.
        }
      }
    });
  }

  @override
  Future<Result<void>> moveVoiceNote(
    VoiceNoteEntity note, {
    required double x,
    required double y,
  }) {
    return _run(() => _remote.moveVoiceNote(note.id, x: x, y: y));
  }

  @override
  Future<Result<String>> getAudioFile(VoiceNoteEntity note) {
    return _run(() async {
      // A note still waiting to upload plays from its recording on the phone.
      final local = note.localPath;
      if (note.sync != VoiceSync.saved &&
          local != null &&
          await File(local).exists()) {
        return local;
      }

      final target = await _cache.fileFor(note.id);
      if (await _cache.isCached(note.id)) return target.path;
      if (note.audioPath.isEmpty) {
        throw const VoiceNoteFailure(VoiceNoteFailureType.noRecording);
      }

      final url = await _remote.createSignedUrl(note.audioPath);
      final part = await _cache.partFileFor(note.id);
      await for (final _ in _download.download(
        url: Uri.parse(url),
        target: part,
      )) {
        // Recordings are small; there is no progress to show.
      }

      // Only a complete download gets the real name.
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      return target.path;
    });
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(_toFailure(e), st);
    }
  }

  VoiceNoteFailure? _asFailure(Exception error) {
    return error is VoiceNoteFailure ? error : null;
  }

  Exception _toFailure(Exception error) {
    final known = _asFailure(error);
    if (known != null) return known;
    if (error is DownloadStatusException) {
      final refused = error.statusCode == 401 ||
          error.statusCode == 403 ||
          error.statusCode == 404;
      return VoiceNoteFailure(
        refused
            ? VoiceNoteFailureType.notAvailable
            : VoiceNoteFailureType.downloadFailed,
      );
    }
    if (error is SocketException ||
        error is http.ClientException ||
        error is TimeoutException) {
      return const VoiceNoteFailure(VoiceNoteFailureType.network);
    }
    if (error is FileSystemException) {
      // 28 (ENOSPC) on Android and iOS, 112 (ERROR_DISK_FULL) on Windows.
      final code = error.osError?.errorCode;
      return VoiceNoteFailure(
        code == 28 || code == 112
            ? VoiceNoteFailureType.diskFull
            : VoiceNoteFailureType.downloadFailed,
      );
    }
    if (error is HttpException) {
      return const VoiceNoteFailure(VoiceNoteFailureType.downloadFailed);
    }
    return error;
  }
}
