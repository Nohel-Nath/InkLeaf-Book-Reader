import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

/// Whether a voice note's recording has reached the server. Only used on the
/// phone.
enum VoiceSync { saved, uploading, failed }

/// A voice note a reader recorded on a page of a book.
class VoiceNoteEntity {
  /// Made on the phone when the note is created, so the recording can be
  /// named before it is uploaded.
  final String id;

  /// The page it is pinned to, starting at 1.
  final int page;

  /// Where the pin sits on the page, from 0 to 1 across and down.
  final double anchorX;
  final double anchorY;

  /// The sentence the note was recorded from, or null for a note on the page.
  final String? quote;

  /// The lines of [quote] as rectangles on the page (0 to 1), two corners
  /// each: top left then bottom right.
  final List<InkPoint> quoteRects;

  /// The reader's name for the note, or null.
  final String? label;

  /// About 36 loudness levels, 0 to 100, for drawing the waveform.
  final List<int> waveform;

  /// Where the recording is in Storage, or empty until it was uploaded.
  final String audioPath;
  final int durationMs;
  final int sizeBytes;
  final DateTime createdAt;
  final VoiceSync sync;

  /// The recording on the phone, until it has been uploaded.
  final String? localPath;

  const VoiceNoteEntity({
    required this.id,
    required this.page,
    required this.anchorX,
    required this.anchorY,
    required this.waveform,
    required this.durationMs,
    required this.createdAt,
    this.quote,
    this.quoteRects = const [],
    this.label,
    this.audioPath = '',
    this.sizeBytes = 0,
    this.sync = VoiceSync.saved,
    this.localPath,
  });

  /// The name shown for the note: its label, or "Voice note".
  String get title {
    final name = label?.trim();
    return name == null || name.isEmpty ? 'Voice note' : name;
  }

  VoiceNoteEntity copyWith({
    int? page,
    double? anchorX,
    double? anchorY,
    VoiceSync? sync,
    String? localPath,
  }) {
    return VoiceNoteEntity(
      id: id,
      page: page ?? this.page,
      anchorX: anchorX ?? this.anchorX,
      anchorY: anchorY ?? this.anchorY,
      quote: quote,
      quoteRects: quoteRects,
      label: label,
      waveform: waveform,
      audioPath: audioPath,
      durationMs: durationMs,
      sizeBytes: sizeBytes,
      createdAt: createdAt,
      sync: sync ?? this.sync,
      localPath: localPath ?? this.localPath,
    );
  }
}
