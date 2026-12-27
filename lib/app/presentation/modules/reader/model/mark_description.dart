import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

/// How a mark is named and described in the Marks and notes list.
extension MarkDescription on AnnotationEntity {
  /// The small label above the mark ("Sticky note", "Pen drawing").
  String get kindLabel => switch (type) {
        AnnotationType.highlight => 'Highlight',
        AnnotationType.underline => 'Underline',
        AnnotationType.strike => 'Strikethrough',
        AnnotationType.pen => 'Pen drawing',
        AnnotationType.marker => 'Marker',
        AnnotationType.line => 'Line',
        AnnotationType.arrow => 'Arrow',
        AnnotationType.rect => 'Rectangle',
        AnnotationType.circle => 'Circle',
        AnnotationType.textbox => 'Text box',
        AnnotationType.note => 'Sticky note',
      };

  /// True for the marks that carry words: the reader's own (a note or text
  /// box) or the text that was selected (a highlight, underline or
  /// strikethrough).
  bool get hasText =>
      type == AnnotationType.note ||
      type == AnnotationType.textbox ||
      type == AnnotationType.highlight ||
      type == AnnotationType.underline ||
      type == AnnotationType.strike;

  /// The line shown under [kindLabel]: the words of a note, text box or
  /// highlighted passage, and a short description for a drawing.
  String get preview {
    switch (type) {
      case AnnotationType.highlight:
      case AnnotationType.underline:
      case AnnotationType.strike:
        final quote = text?.trim() ?? '';
        return quote.isEmpty ? 'Selected text' : quote;
      case AnnotationType.note:
      case AnnotationType.textbox:
        final words = text?.trim() ?? '';
        return words.isEmpty ? 'Empty note' : words;
      case AnnotationType.pen:
        return 'Drawn freehand with the pen';
      case AnnotationType.marker:
        return 'Highlighted by hand with the marker';
      case AnnotationType.line:
        return 'A straight line';
      case AnnotationType.arrow:
        return 'An arrow';
      case AnnotationType.rect:
        return 'A box around part of the page';
      case AnnotationType.circle:
        return 'A circle around part of the page';
    }
  }
}
