import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/marks_filter.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_note_player.dart';

/// The state of the Marks and notes screen: the reader's marks and voice notes
/// in the book, the chip chosen, and the colour chosen.
class MarksViewModel extends ViewModel {
  /// Plays voice notes from the list; the same player the Reader uses.
  final VoiceNotePlayer player = getIt<VoiceNotePlayer>();

  late final MutableState<List<AnnotationEntity>> marks =
      createMutableState<List<AnnotationEntity>>(initialValue: const []);

  late final MutableState<List<VoiceNoteEntity>> voiceNotes =
      createMutableState<List<VoiceNoteEntity>>(initialValue: const []);

  late final MutableState<MarksFilter> filter =
      createMutableState<MarksFilter>(initialValue: MarksFilter.all);

  /// The colour (0xRRGGBB) the list is narrowed to, or null for every colour.
  late final MutableState<int?> color =
      createMutableState<int?>(initialValue: null);

  /// A message about a voice note that could not be played. Set with
  /// forceUpdate, so the same message shows again.
  late final MutableState<String?> message =
      createMutableState<String?>(initialValue: null);

  void setMarks(List<AnnotationEntity> value) => marks.value = value;

  void setVoiceNotes(List<VoiceNoteEntity> value) => voiceNotes.value = value;

  void selectFilter(MarksFilter value) => filter.value = value;

  /// Tapping the colour that is already chosen shows every colour again.
  void toggleColor(int value) {
    color.value = color.value == value ? null : value;
  }

  /// Plays the voice note, or pauses it if it is the one playing.
  Future<void> togglePlay(VoiceNoteEntity note) async {
    final problem = await player.toggle(note);
    if (problem != null) message.forceUpdate(problem);
  }

  /// How many marks the chip [value] covers (the number shown on it).
  int countOf(MarksFilter value) {
    final marksCount = marks.value.where(value.matches).length;
    return marksCount + (value.includesVoice ? voiceNotes.value.length : 0);
  }

  /// The colours used by the marks, in the order they were first used.
  List<int> get colors {
    final seen = <int>[];
    for (final mark in marks.value) {
      if (!seen.contains(mark.color)) seen.add(mark.color);
    }
    return seen;
  }

  /// When [item] (a mark or a voice note) was made. One whose time is not
  /// known counts as the oldest.
  static DateTime _madeAt(Object item) {
    final time = item is AnnotationEntity
        ? item.createdAt
        : (item as VoiceNoteEntity).createdAt;
    return time ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Orders two items, a mark or a voice note, newest first. Two marks made
  /// in the same instant keep the order they were drawn in on this phone.
  static int _newestFirst(Object a, Object b) {
    final byTime = _madeAt(b).compareTo(_madeAt(a));
    if (byTime != 0) return byTime;
    if (a is AnnotationEntity && b is AnnotationEntity) {
      return b.key.compareTo(a.key);
    }
    return 0;
  }

  /// The marks and voice notes that pass the chip and the colour, grouped
  /// under their page. Inside a page the newest comes first, and the page
  /// whose newest item is the most recent comes first, so a page marked a
  /// minute ago is above one marked last week. A voice note has no colour, so
  /// choosing one hides them.
  List<MapEntry<int, List<Object>>> get groups {
    final chosenFilter = filter.value;
    final chosenColor = color.value;
    final byPage = <int, List<Object>>{};
    for (final mark in marks.value) {
      if (!chosenFilter.matches(mark)) continue;
      if (chosenColor != null && mark.color != chosenColor) continue;
      byPage.putIfAbsent(mark.page, () => []).add(mark);
    }
    if (chosenFilter.includesVoice && chosenColor == null) {
      for (final note in voiceNotes.value) {
        byPage.putIfAbsent(note.page, () => []).add(note);
      }
    }
    for (final items in byPage.values) {
      items.sort(_newestFirst);
    }
    final pages = byPage.keys.toList()
      ..sort((a, b) {
        final byNewest = _newestFirst(byPage[a]!.first, byPage[b]!.first);
        // The same instant on both: the higher page first.
        return byNewest != 0 ? byNewest : b.compareTo(a);
      });
    return [for (final page in pages) MapEntry(page, byPage[page]!)];
  }
}
