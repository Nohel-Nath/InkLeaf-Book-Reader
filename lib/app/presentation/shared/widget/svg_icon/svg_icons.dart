import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_path_parser.dart';

/// Line icons from the design, kept as the SVG path data of the prototype
/// (24 x 24 grid). Used by the Reader; the older icons live in `StrokeIcons`.
enum SvgIcons {
  bookmark(['M6 3h12v18l-6-4-6 4z']),
  grid([
    'M5.5 4h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4a1.5 1.5 0 0 1-1.5-1.5v-4a1.5 1.5 0 0 1 1.5-1.5z',
    'M14.5 4h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4a1.5 1.5 0 0 1-1.5-1.5v-4a1.5 1.5 0 0 1 1.5-1.5z',
    'M5.5 13h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4a1.5 1.5 0 0 1-1.5-1.5v-4a1.5 1.5 0 0 1 1.5-1.5z',
    'M14.5 13h4a1.5 1.5 0 0 1 1.5 1.5v4a1.5 1.5 0 0 1-1.5 1.5h-4a1.5 1.5 0 0 1-1.5-1.5v-4a1.5 1.5 0 0 1 1.5-1.5z',
  ]),
  note(['M5 4h14v11l-5 5H5z', 'M14 20v-5h5']),
  pen(['M16 3l5 5L8 21H3v-5z']),
  zoom([
    'M4 11a7 7 0 1 0 14 0a7 7 0 1 0 -14 0',
    'M20 20l-3.5-3.5M11 8v6M8 11h6',
  ]),
  spark([
    'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z',
    'M19 15.5l.7 1.8 1.8.7-1.8.7-.7 1.8-.7-1.8-1.8-.7 1.8-.7z',
  ]),
  x(['M6 6l12 12M18 6L6 18']),
  marker(['M14 4l6 6-7 7-6-6z', 'M7 11l-3 6 3 3 6-3']),
  line(['M5 19L19 5']),
  arrow(['M5 19L19 5M9 5h10v10']),
  rect([
    'M5.5 6h13a1.5 1.5 0 0 1 1.5 1.5v9a1.5 1.5 0 0 1-1.5 1.5h-13a1.5 1.5 0 0 1-1.5-1.5v-9a1.5 1.5 0 0 1 1.5-1.5z',
  ]),
  circle(['M4 12a8 8 0 1 0 16 0a8 8 0 1 0 -16 0']),
  text(['M5 7V4h14v3M12 4v16M9 20h6']),
  eraser(['M8 20h12', 'M4 15l9-9 6 6-7 7H8z']),
  undo(['M9 14L4 9l5-5', 'M4 9h10a6 6 0 0 1 0 12h-3']),
  redo(['M15 14l5-5-5-5', 'M20 9H10a6 6 0 0 0 0 12h3']),
  underline(['M7 4v7a5 5 0 0 0 10 0V4M5 21h14']),
  strike([
    'M4 12h16M16 6.5C15 5 13.6 4 12 4c-2.5 0-4.5 1.5-4.5 3.5C7.5 9.5 9 10.5 12 11M8 17.5C9 19 10.4 20 12 20c2.5 0 4.5-1.5 4.5-3.5',
  ]),
  copy([
    'M10 8h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-8a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2z',
    'M16 8V5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h3',
  ]),
  mic([
    'M9 6a3 3 0 0 1 6 0v5a3 3 0 0 1-6 0z',
    'M5 11a7 7 0 0 0 14 0M12 18v3M8 21h8',
  ]),
  play(['M8 5.5v13l11-6.5z']),
  pause([
    'M6.5 5H9a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H6.5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z',
    'M15 5h2.5a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H15a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z',
  ]),
  stop([
    'M8.5 6h7A2.5 2.5 0 0 1 18 8.5v7a2.5 2.5 0 0 1-2.5 2.5h-7A2.5 2.5 0 0 1 6 15.5v-7A2.5 2.5 0 0 1 8.5 6z',
  ]);

  final List<String> paths;

  const SvgIcons(this.paths);
}

final Map<SvgIcons, List<Path>> _parsed = {};

List<Path> _pathsOf(SvgIcons icon) {
  return _parsed.putIfAbsent(
    icon,
        () => [for (final data in icon.paths) parseSvgPath(data)],
  );
}

/// A line icon with a round 1.8 stroke. With [fillColor] the shape is filled
/// as well (used for an active bookmark).
class SvgIcon extends StatelessWidget {
  final SvgIcons icon;
  final double size;
  final Color color;
  final double strokeWidth;
  final Color? fillColor;

  const SvgIcon(
      this.icon, {
        required this.color,
        this.size = 20,
        this.strokeWidth = 1.8,
        this.fillColor,
        super.key,
      });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SvgIconPainter(icon, color, strokeWidth, fillColor),
    );
  }
}

class _SvgIconPainter extends CustomPainter {
  final SvgIcons icon;
  final Color color;
  final double strokeWidth;
  final Color? fillColor;

  const _SvgIconPainter(this.icon, this.color, this.strokeWidth, this.fillColor);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paths = _pathsOf(icon);

    final fill = fillColor;
    if (fill != null) {
      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = fill;
      for (final path in paths) {
        canvas.drawPath(path, fillPaint);
      }
    }

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final path in paths) {
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(_SvgIconPainter oldDelegate) {
    return oldDelegate.icon != icon ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.fillColor != fillColor;
  }
}