import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/voice_note_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/voice_note/voice_note_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VoiceNoteRemoteDataSourceImpl implements VoiceNoteRemoteDataSource {
  final SupabaseClient _client;

  VoiceNoteRemoteDataSourceImpl(this._client);

  static const String _bucket = 'voice-notes';

  /// How long a link to a recording stays valid.
  static const int _signedUrlSeconds = 60 * 60;

  static const String _columns = 'id, page, anchor_x, anchor_y, quote, '
      'quote_rects, label, waveform, audio_path, duration_ms, size_bytes, '
      'created_at';

  @override
  Future<List<VoiceNoteEntity>> getVoiceNotes(String bookId) {
    return _guard('getVoiceNotes', () async {
      final userId = _requireUserId();
      final rows = await _client
          .from('voice_notes')
          .select(_columns)
          .eq('user_id', userId)
          .eq('book_id', bookId)
          .order('created_at');
      return rows.map(_toEntity).whereType<VoiceNoteEntity>().toList();
    });
  }

  /// The recording goes up first and the row second, so a note never points
  /// at a file that is not there. If the row is refused, the file is removed
  /// again.
  @override
  Future<VoiceNoteEntity> addVoiceNote({
    required String bookId,
    required VoiceNoteEntity note,
  }) {
    return _guard('addVoiceNote', () async {
      final userId = _requireUserId();
      final localPath = note.localPath;
      if (localPath == null) {
        throw const VoiceNoteFailure(VoiceNoteFailureType.noRecording);
      }
      final file = File(localPath);
      if (!await file.exists()) {
        throw const VoiceNoteFailure(VoiceNoteFailureType.noRecording);
      }
      final size = await file.length();
      final path = '$userId/$bookId/${note.id}.m4a';

      try {
        await _client.storage.from(_bucket).upload(
              path,
              file,
              fileOptions: const FileOptions(contentType: 'audio/mp4'),
            );
      } on StorageException catch (e) {
        // A retry after an upload that did get through: the file is there.
        if (e.statusCode != '409') rethrow;
      }

      try {
        final row = await _client
            .from('voice_notes')
            .insert({
              'id': note.id,
              'user_id': userId,
              'book_id': bookId,
              'page': note.page,
              'anchor_x': note.anchorX,
              'anchor_y': note.anchorY,
              'quote': note.quote,
              'quote_rects': note.quoteRects.isEmpty
                  ? null
                  : _rectsToJson(note.quoteRects),
              'label': _cleanLabel(note.label),
              'waveform': note.waveform,
              'audio_path': path,
              'duration_ms': note.durationMs,
              'size_bytes': size,
            })
            .select(_columns)
            .single();
        final saved = _toEntity(row);
        if (saved == null) {
          throw const VoiceNoteFailure(VoiceNoteFailureType.unknown);
        }
        return saved;
      } on PostgrestException catch (e) {
        // The row is already there (a retry after the answer was lost).
        if (e.code == '23505') {
          final existing = await _client
              .from('voice_notes')
              .select(_columns)
              .eq('id', note.id)
              .maybeSingle();
          final saved = existing == null ? null : _toEntity(existing);
          if (saved != null) return saved;
        }
        await _removeFileQuietly(path);
        rethrow;
      }
    });
  }

  /// Deletes the row and checks it is gone, then the recording. The row goes
  /// first, so a failed file delete leaves an unused file and never a note
  /// that cannot be played.
  @override
  Future<void> removeVoiceNote(VoiceNoteEntity note) {
    return _guard('removeVoiceNote', () async {
      final userId = _requireUserId();
      final deleted = await _client
          .from('voice_notes')
          .delete()
          .eq('id', note.id)
          .eq('user_id', userId)
          .select('id')
          .maybeSingle();
      if (deleted == null) {
        final stillThere = await _client
            .from('voice_notes')
            .select('id')
            .eq('id', note.id)
            .maybeSingle();
        if (stillThere != null) {
          throw const VoiceNoteFailure(VoiceNoteFailureType.notAllowed);
        }
      }
      if (note.audioPath.isNotEmpty) await _removeFileQuietly(note.audioPath);
    });
  }

  /// Updates the pin position and checks a row really changed: the database
  /// answers "nothing updated" when a rule blocks the change.
  @override
  Future<void> moveVoiceNote(
    String id, {
    required double x,
    required double y,
  }) {
    return _guard('moveVoiceNote', () async {
      final userId = _requireUserId();
      final updated = await _client
          .from('voice_notes')
          .update({'anchor_x': x, 'anchor_y': y})
          .eq('id', id)
          .eq('user_id', userId)
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw const VoiceNoteFailure(VoiceNoteFailureType.notAvailable);
      }
    });
  }

  @override
  Future<String> createSignedUrl(String audioPath) {
    return _guard('createSignedUrl', () {
      return _client.storage
          .from(_bucket)
          .createSignedUrl(audioPath, _signedUrlSeconds);
    });
  }

  Future<void> _removeFileQuietly(String path) async {
    try {
      await _client.storage.from(_bucket).remove([path]);
    } catch (error) {
      debugPrint('[VoiceNotes] could not remove $path: $error');
    }
  }

  String? _cleanLabel(String? label) {
    final text = label?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  List<List<double>> _rectsToJson(List<InkPoint> points) {
    return [
      for (var i = 0; i + 1 < points.length; i += 2)
        [points[i].x, points[i].y, points[i + 1].x, points[i + 1].y],
    ];
  }

  /// A row as an entity, or null if it cannot be read, so one odd row never
  /// hides the others.
  VoiceNoteEntity? _toEntity(Map<String, dynamic> row) {
    try {
      final rects = <InkPoint>[];
      final rawRects = row['quote_rects'];
      if (rawRects is List) {
        for (final rect in rawRects) {
          final b = (rect as List).map((v) => (v as num).toDouble()).toList();
          rects
            ..add(InkPoint(b[0], b[1]))
            ..add(InkPoint(b[2], b[3]));
        }
      }
      return VoiceNoteEntity(
        id: row['id'] as String,
        page: (row['page'] as num).toInt(),
        anchorX: (row['anchor_x'] as num).toDouble(),
        anchorY: (row['anchor_y'] as num).toDouble(),
        quote: row['quote'] as String?,
        quoteRects: rects,
        label: row['label'] as String?,
        waveform: [
          for (final level in (row['waveform'] as List? ?? const []))
            (level as num).toInt(),
        ],
        audioPath: row['audio_path'] as String,
        durationMs: (row['duration_ms'] as num).toInt(),
        sizeBytes: (row['size_bytes'] as num).toInt(),
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      );
    } catch (error) {
      debugPrint('[VoiceNotes] skipped an unreadable row: $error');
      return null;
    }
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const VoiceNoteFailure(VoiceNoteFailureType.notSignedIn);
    }
    return user.id;
  }

  /// Runs [run] and turns Supabase and network errors into
  /// [VoiceNoteFailure], logging what really happened.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[VoiceNotes] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[VoiceNotes] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on VoiceNoteFailure catch (e) {
      debugPrint('[VoiceNotes] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[VoiceNotes] $action: PostgrestException after '
        '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
        'details=${e.details}',
      );
      // 23514 is "check violation": either the cap on notes in a book or a
      // value the table refuses.
      if (e.code == '23514') {
        final tooMany = e.message.contains('Too many voice notes');
        throw VoiceNoteFailure(
          tooMany ? VoiceNoteFailureType.tooMany : VoiceNoteFailureType.invalid,
        );
      }
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const VoiceNoteFailure(VoiceNoteFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw VoiceNoteFailure(
        status != null && status >= 500
            ? VoiceNoteFailureType.serverError
            : VoiceNoteFailureType.unknown,
      );
    } on StorageException catch (e) {
      debugPrint(
        '[VoiceNotes] $action: StorageException ${e.statusCode} ${e.message}',
      );
      switch (e.statusCode) {
        case '401':
        case '403':
          throw const VoiceNoteFailure(VoiceNoteFailureType.notAllowed);
        case '404':
          throw const VoiceNoteFailure(VoiceNoteFailureType.notAvailable);
        case '413':
        case '415':
          throw const VoiceNoteFailure(VoiceNoteFailureType.invalid);
        default:
          final status = int.tryParse(e.statusCode ?? '');
          throw VoiceNoteFailure(
            status != null && status >= 500
                ? VoiceNoteFailureType.serverError
                : VoiceNoteFailureType.unknown,
          );
      }
    } on SocketException catch (e) {
      debugPrint('[VoiceNotes] $action: SocketException ${e.message}');
      throw const VoiceNoteFailure(VoiceNoteFailureType.network);
    } on TimeoutException {
      debugPrint('[VoiceNotes] $action: timed out');
      throw const VoiceNoteFailure(VoiceNoteFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[VoiceNotes] $action: unexpected ${e.runtimeType}: $e\n$st');
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw VoiceNoteFailure(
        isConnectionProblem
            ? VoiceNoteFailureType.network
            : VoiceNoteFailureType.unknown,
      );
    }
  }
}
