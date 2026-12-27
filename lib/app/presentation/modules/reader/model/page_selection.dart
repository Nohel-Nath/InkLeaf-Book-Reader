import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

/// Text the reader has selected on one page: the lines it covers and the
/// words in it.
class PageSelection {
  /// The page, starting at 1.
  final int page;

  /// The lines as rectangles on the page (0 to 1), two corners each: top left
  /// then bottom right.
  final List<InkPoint> points;

  /// The selected words, on one line with single spaces.
  final String text;

  const PageSelection({
    required this.page,
    required this.points,
    required this.text,
  });
}
