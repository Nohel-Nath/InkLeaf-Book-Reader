import 'package:inkleaf/app/domain/entities/free_reason.dart';

/// What the admin entered for a new classic book, already checked and
/// cleaned up, ready to be published.
class ClassicBookDraft {
  final String title;
  final String author;
  final int firstPublished;
  final FreeReason freeReason;

  /// Which edition or translation this is, when known.
  final String? edition;

  /// Who published this edition, and in which year, when known.
  final String? publisher;
  final int? publicationYear;

  /// Where the PDF is on this device. Empty when the PDF is copied from a
  /// book instead (see [copyFromBookId]).
  final String filePath;
  final int fileSizeBytes;

  /// When set, the PDF is copied from this book's file (a reader's submitted
  /// book) instead of uploaded from the device. The original is not changed.
  final String? copyFromBookId;

  const ClassicBookDraft({
    required this.title,
    required this.author,
    required this.firstPublished,
    required this.freeReason,
    required this.filePath,
    required this.fileSizeBytes,
    this.edition,
    this.publisher,
    this.publicationYear,
    this.copyFromBookId,
  });
}
