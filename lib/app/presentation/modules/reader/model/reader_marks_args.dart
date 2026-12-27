import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';

/// What the Reader hands to the Marks and notes screen when it opens it.
class ReaderMarksArgs {
  final String bookTitle;

  /// The reader's marks in this book.
  final List<AnnotationEntity> marks;

  /// The reader's voice notes in this book.
  final List<VoiceNoteEntity> voiceNotes;

  const ReaderMarksArgs({
    required this.bookTitle,
    required this.marks,
    this.voiceNotes = const [],
  });
}
