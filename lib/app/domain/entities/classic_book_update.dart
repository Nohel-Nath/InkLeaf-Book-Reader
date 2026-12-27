import 'package:inkleaf/app/domain/entities/free_reason.dart';

/// The new details for an existing classic book, already checked and
/// cleaned up.
class ClassicBookUpdate {
  final String id;
  final String title;
  final String author;
  final int firstPublished;
  final FreeReason freeReason;

  const ClassicBookUpdate({
    required this.id,
    required this.title,
    required this.author,
    required this.firstPublished,
    required this.freeReason,
  });
}
