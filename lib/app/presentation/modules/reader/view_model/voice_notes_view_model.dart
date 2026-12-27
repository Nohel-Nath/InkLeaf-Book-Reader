import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/domain/use_case/add_voice_note_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_voice_notes_use_case.dart';
import 'package:inkleaf/app/domain/use_case/move_voice_note_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_voice_note_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_note_player.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_record_view_model.dart';
import 'package:inkleaf/app/utils/voice_note_failure_message.dart';
import 'package:uuid/uuid.dart';

/// The voice notes of the book being read: loading them, adding a new one
/// (pinned beside a selected line, or at a spot the reader taps), and removing
/// one. A new note shows on the page at once and uploads in the background; one
/// that fails keeps a red dot until [retry] sends it again.
class VoiceNotesViewModel extends ViewModel {
  final String bookId;

  VoiceNotesViewModel(this.bookId);

  final GetVoiceNotesUseCase _getVoiceNotes = getIt<GetVoiceNotesUseCase>();
  final AddVoiceNoteUseCase _addVoiceNote = getIt<AddVoiceNoteUseCase>();
  final RemoveVoiceNoteUseCase _removeVoiceNote =
      getIt<RemoveVoiceNoteUseCase>();
  final MoveVoiceNoteUseCase _moveVoiceNote = getIt<MoveVoiceNoteUseCase>();

  /// Plays recordings, for the Reader and the Marks screen alike.
  final VoiceNotePlayer player = getIt<VoiceNotePlayer>();

  VoicePlaybackService get playback => player.playback;

  /// The reader's voice notes in this book.
  late final MutableState<List<VoiceNoteEntity>> notes =
      createMutableState<List<VoiceNoteEntity>>(initialValue: const []);

  /// A recording waiting for the reader to tap where its pin goes, or null.
  late final MutableState<VoiceNoteEntity?> placing =
      createMutableState<VoiceNoteEntity?>(initialValue: null);

  /// A message about a note that could not be loaded, saved, removed or
  /// played. Set with forceUpdate, so the same message shows again.
  late final MutableState<String?> message =
      createMutableState<String?>(initialValue: null);

  /// A short hint that is not an error, such as "wait for this note to
  /// finish saving". It shows briefly and goes away by itself, with no Retry.
  late final MutableState<String?> notice =
      createMutableState<String?>(initialValue: null);

  /// The note whose pin the reader is holding and dragging, or null.
  late final MutableState<String?> lifted =
      createMutableState<String?>(initialValue: null);

  /// Where the lifted pin was picked up, to put it back if saving fails.
  VoiceNoteEntity? _pickedUp;

  bool _loadFailed = false;
  bool _disposed = false;

  /// Fetches all of the reader's voice notes in the book in one request.
  Future<void> load() async {
    final result = await _getVoiceNotes(bookId);
    if (_disposed) return;
    switch (result) {
      case Ok(:final value):
        _loadFailed = false;
        // Anything recorded while this was loading stays.
        final known = {for (final note in notes.value) note.id};
        notes.value = _inOrder([
          ...value,
          ...notes.value.where((note) => !value.any((v) => v.id == note.id)),
        ]);
        debugPrint('[Voice] ${value.length} voice notes loaded '
            '(${known.length} already here)');
      case Error(:final error):
        debugPrint('[Voice] could not load the voice notes: $error');
        _loadFailed = true;
        message.forceUpdate(voiceNoteErrorMessage(error));
    }
  }

  /// A note made from a finished recording, not yet saved.
  VoiceNoteEntity draftFrom(
    VoiceRecordingResult recording, {
    required int page,
    required double anchorX,
    required double anchorY,
    String? quote,
    List<InkPoint> quoteRects = const [],
  }) {
    return VoiceNoteEntity(
      id: const Uuid().v4(),
      page: page,
      anchorX: anchorX,
      anchorY: anchorY,
      quote: quote,
      quoteRects: quoteRects,
      label: recording.label,
      waveform: recording.waveform,
      durationMs: recording.durationMs,
      createdAt: DateTime.now(),
      sync: VoiceSync.uploading,
      localPath: recording.path,
    );
  }

  // ------------------------------------------------------- placing

  /// The reader recorded from the top bar: now they pick the spot.
  void startPlacing(VoiceNoteEntity draft) => placing.value = draft;

  /// Gives up on placing: the recording is thrown away.
  void cancelPlacing() {
    final draft = placing.value;
    placing.value = null;
    if (draft != null) unawaited(_discard(draft));
  }

  /// The reader tapped the page at ([x], [y]), 0 to 1: the pin goes there.
  void placeAt({required int page, required double x, required double y}) {
    final draft = placing.value;
    if (draft == null) return;
    placing.value = null;
    add(draft.copyWith(page: page, anchorX: x, anchorY: y));
  }

  // -------------------------------------------------------- saving

  /// Puts the note on the page and uploads it in the background.
  void add(VoiceNoteEntity note) {
    final pending = note.copyWith(sync: VoiceSync.uploading);
    notes.value = _inOrder([...notes.value, pending]);
    unawaited(_upload(pending));
  }

  Future<void> _upload(VoiceNoteEntity note) async {
    final result = await _addVoiceNote(bookId: bookId, note: note);
    if (_disposed) return;
    switch (result) {
      case Ok(:final value):
        _replace(note.id, (_) => value);
      case Error(:final error):
        debugPrint('[Voice] could not save a voice note: $error');
        _replace(note.id, (n) => n.copyWith(sync: VoiceSync.failed));
        message.forceUpdate(voiceNoteErrorMessage(error));
    }
  }

  /// Sends again everything that failed: the load, and every unsaved note.
  Future<void> retry() async {
    if (_loadFailed) await load();
    final failed = [
      for (final note in notes.value)
        if (note.sync == VoiceSync.failed) note,
    ];
    for (final note in failed) {
      final pending = note.copyWith(sync: VoiceSync.uploading);
      _replace(note.id, (_) => pending);
      unawaited(_upload(pending));
    }
  }

  /// Removes the note. It leaves the page at once; if the server refuses, it
  /// comes back with a message.
  Future<void> remove(VoiceNoteEntity note) async {
    if (playback.currentId.value == note.id) await playback.stop();
    notes.value = [
      for (final other in notes.value)
        if (other.id != note.id) other,
    ];
    final result = await _removeVoiceNote(note);
    if (_disposed) return;
    if (result case Error(:final error)) {
      debugPrint('[Voice] could not remove a voice note: $error');
      notes.value = _inOrder([...notes.value, note]);
      message.forceUpdate(voiceNoteErrorMessage(error));
    }
  }

  // -------------------------------------------------------- moving

  /// Picks up the pin of [note] so it can be dragged. Returns false when it
  /// cannot be moved yet (it is still saving).
  bool beginMove(VoiceNoteEntity note) {
    if (note.sync == VoiceSync.uploading) {
      notice.forceUpdate('Wait for this voice note to finish saving.');
      return false;
    }
    if (note.sync == VoiceSync.failed) {
      message.forceUpdate(
        "This voice note didn't save yet. Tap Retry to send it again.",
      );
      return false;
    }
    _pickedUp = note;
    lifted.value = note.id;
    return true;
  }

  /// The finger is at ([x], [y]), measured on the page (0 to 1 across the page
  /// itself, a little beyond that in the space around it): the lifted pin
  /// follows. The screen keeps the finger inside the Reader area; the clamp
  /// here only guards the range the database accepts.
  void moveTo({required double x, required double y}) {
    final id = lifted.value;
    if (id == null) return;
    _replace(
      id,
      (note) => note.copyWith(
        anchorX: x.clamp(-2.0, 3.0).toDouble(),
        anchorY: y.clamp(-2.0, 3.0).toDouble(),
      ),
    );
  }

  /// The finger lifted: the pin stays where it is and the new place is saved.
  /// If saving fails the pin goes back, with a message.
  Future<void> endMove() async {
    final id = lifted.value;
    final origin = _pickedUp;
    lifted.value = null;
    _pickedUp = null;
    if (id == null || origin == null) return;

    final moved = notes.value.where((note) => note.id == id).firstOrNull;
    if (moved == null) return;
    if (moved.anchorX == origin.anchorX && moved.anchorY == origin.anchorY) {
      return;
    }
    final result = await _moveVoiceNote(
      moved,
      x: moved.anchorX,
      y: moved.anchorY,
    );
    if (_disposed) return;
    if (result case Error(:final error)) {
      debugPrint('[Voice] could not save the new pin place: $error');
      _replace(
        id,
        (note) => note.copyWith(
          anchorX: origin.anchorX,
          anchorY: origin.anchorY,
        ),
      );
      message.forceUpdate(voiceNoteErrorMessage(error));
    }
  }

  // ------------------------------------------------------- playing

  /// A pin was tapped: plays that note (the player card shows it).
  Future<void> onPinTapped(VoiceNoteEntity note) async {
    final problem = await player.open(note);
    if (problem != null && !_disposed) message.forceUpdate(problem);
  }

  /// Play or pause from the player card.
  Future<void> toggle(VoiceNoteEntity note) async {
    final problem = await player.toggle(note);
    if (problem != null && !_disposed) message.forceUpdate(problem);
  }

  // ---------------------------------------------------------- misc

  void _replace(
    String id,
    VoiceNoteEntity Function(VoiceNoteEntity note) change,
  ) {
    if (!notes.value.any((note) => note.id == id)) return;
    notes.value = [
      for (final note in notes.value) note.id == id ? change(note) : note,
    ];
  }

  List<VoiceNoteEntity> _inOrder(List<VoiceNoteEntity> list) {
    return [...list]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> _discard(VoiceNoteEntity draft) async {
    final result = await _removeVoiceNote(draft);
    if (result case Error(:final error)) {
      debugPrint('[Voice] could not discard a recording: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    // Leaving the Reader ends playback.
    unawaited(playback.stop());
    super.dispose();
  }
}
