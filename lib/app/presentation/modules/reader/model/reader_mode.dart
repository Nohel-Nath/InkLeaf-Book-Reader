import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';

enum ReaderMode { read, select, draw }

/// The drawing tools, in the order they appear in the draw panel.
enum DrawTool {
  pen('Pen', SvgIcons.pen),
  marker('Marker', SvgIcons.marker),
  line('Line', SvgIcons.line),
  arrow('Arrow', SvgIcons.arrow),
  rectangle('Rectangle', SvgIcons.rect),
  circle('Circle', SvgIcons.circle),
  textBox('Text box', SvgIcons.text),
  stickyNote('Sticky note', SvgIcons.note),
  eraser('Eraser', SvgIcons.eraser);

  final String label;
  final SvgIcons icon;

  const DrawTool(this.label, this.icon);
}

extension DrawToolAnnotation on DrawTool {
  /// The kind of mark this tool leaves on the page, or null for the eraser.
  AnnotationType? get annotationType => switch (this) {
        DrawTool.pen => AnnotationType.pen,
        DrawTool.marker => AnnotationType.marker,
        DrawTool.line => AnnotationType.line,
        DrawTool.arrow => AnnotationType.arrow,
        DrawTool.rectangle => AnnotationType.rect,
        DrawTool.circle => AnnotationType.circle,
        DrawTool.textBox => AnnotationType.textbox,
        DrawTool.stickyNote => AnnotationType.note,
        DrawTool.eraser => null,
      };
}
