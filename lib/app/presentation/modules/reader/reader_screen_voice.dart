part of 'reader_screen.dart';

/// The reader's voice note actions: the player, recording and deleting.
extension _ReaderVoiceActions on _ReaderScreenState {
  /// The player card for the voice note that is loaded, or nothing.
  Widget _buildVoicePlayer() {
    final id = voice.playback.currentId.value;
    final note = id == null
        ? null
        : voice.notes.value.where((n) => n.id == id).firstOrNull;
    if (note == null) return const SizedBox.shrink();
    return VoicePlayerCard(
        note: note,
        playback: voice.playback,
        fetchingId: voice.player.fetchingId,
        onToggle: () => voice.toggle(note),
        onDelete: () => _confirmDeleteVoice(note),
        onClose: voice.playback.stop,
      );
  }

  /// The mic in the top bar: records a note for the page being read, then the
  /// reader taps where its pin goes.
  Future<void> _recordVoiceForPage() async {
    if (draw.isDrawing ||
        voice.placing.value != null ||
        vm.pageCount.value == 0) {
      return;
    }
    final page = vm.currentPage.value;
    final recording = await VoiceRecordSheet.show(
      context,
      page: page,
      primaryLabel: 'Place on page',
    );
    if (!mounted || recording == null) return;
    voice.startPlacing(
      voice.draftFrom(recording, page: page, anchorX: 0.95, anchorY: 0.1),
    );
  }

  /// Voice in the selection menu: records a note about the selected line and
  /// pins it beside that line.
  Future<void> _recordVoiceForSelection() async {
    final current = selection.selection.value;
    if (current == null) return;
    selection.clear();
    final recording = await VoiceRecordSheet.show(
      context,
      page: current.page,
      quote: current.text,
      primaryLabel: 'Save',
    );
    if (!mounted || recording == null) return;
    // Beside the first selected line: level with its middle, just past its end.
    final top = current.points[0];
    final bottom = current.points[1];
    final x = (bottom.x + 0.03).clamp(0.05, 0.95).toDouble();
    final y = ((top.y + bottom.y) / 2).clamp(0.03, 0.97).toDouble();
    voice.add(
      voice.draftFrom(
        recording,
        page: current.page,
        anchorX: x,
        anchorY: y,
        quote: current.text,
        quoteRects: current.points,
      ),
    );
  }

  Future<void> _confirmDeleteVoice(VoiceNoteEntity note) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete this voice note?',
      message: 'The recording on page ${note.page} will be removed. '
          "You can't undo this.",
    );
    if (!confirmed || !mounted) return;
    await voice.remove(note);
  }

  /// A hint about a voice note: a short toast that goes away by itself.
  void _onVoiceNotice() {
    final notice = voice.notice.value;
    if (notice != null) _toast(notice);
  }

  /// A voice note could not be loaded, saved, removed or played: say so, and
  /// offer to try again.
  void _onVoiceMessage() {
    final message = voice.message.value;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    showError(message: message, onRetry: voice.retry);
  }
}
