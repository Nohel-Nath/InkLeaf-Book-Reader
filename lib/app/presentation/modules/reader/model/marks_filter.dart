import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

/// The filter chips of the Marks and notes screen.
enum MarksFilter {
  all('All'),
  highlights('Highlights'),
  notes('Notes'),
  drawings('Drawings'),
  voice('Voice');

  final String label;

  const MarksFilter(this.label);

  /// Whether voice notes belong under this chip. They are not annotations, so
  /// [matches] never sees them.
  bool get includesVoice =>
      this == MarksFilter.all || this == MarksFilter.voice;

  /// Whether [mark] belongs under this chip.
  ///
  /// Highlights are the marks made on selected text: highlight, underline and
  /// strikethrough.
  bool matches(AnnotationEntity mark) {
    switch (this) {
      case MarksFilter.all:
        return true;
      case MarksFilter.highlights:
        return mark.type == AnnotationType.highlight ||
            mark.type == AnnotationType.underline ||
            mark.type == AnnotationType.strike;
      case MarksFilter.notes:
        return mark.type == AnnotationType.note ||
            mark.type == AnnotationType.textbox;
      case MarksFilter.drawings:
        return mark.type == AnnotationType.pen ||
            mark.type == AnnotationType.marker ||
            mark.type == AnnotationType.line ||
            mark.type == AnnotationType.arrow ||
            mark.type == AnnotationType.rect ||
            mark.type == AnnotationType.circle;
      case MarksFilter.voice:
        return false;
    }
  }
}
