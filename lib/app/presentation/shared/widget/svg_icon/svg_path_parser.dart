import 'dart:ui';

final RegExp _tokenPattern = RegExp(
  r'[MmLlHhVvCcSsQqAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
);

bool _isCommand(String token) => RegExp(r'^[A-Za-z]$').hasMatch(token);

/// Turns SVG path data (the `d` of a `<path>`) into a [Path].
///
/// Supports M, L, H, V, C, S, Q, A and Z, absolute and relative, which is
/// everything the icons and strokes in the design use. Arc flags must be
/// separated by spaces: write `a5 5 0 0 0 10 0`, not `a5 5 0 00 10 0`.
Path parseSvgPath(String data) {
  final tokens =
  _tokenPattern.allMatches(data).map((m) => m.group(0)!).toList();
  final path = Path();
  var index = 0;
  var x = 0.0;
  var y = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  double? lastControlX;
  double? lastControlY;

  double next() => double.parse(tokens[index++]);
  bool hasNumber() => index < tokens.length && !_isCommand(tokens[index]);

  while (index < tokens.length) {
    final command = tokens[index++];
    final upper = command.toUpperCase();
    final relative = command != upper;

    if (upper == 'Z') {
      path.close();
      x = startX;
      y = startY;
      lastControlX = null;
      lastControlY = null;
      continue;
    }

    var first = true;
    do {
      double? controlX;
      double? controlY;
      switch (upper) {
        case 'M':
          {
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            if (first) {
              path.moveTo(nx, ny);
              startX = nx;
              startY = ny;
            } else {
              path.lineTo(nx, ny);
            }
            x = nx;
            y = ny;
          }
        case 'L':
          {
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            path.lineTo(nx, ny);
            x = nx;
            y = ny;
          }
        case 'H':
          {
            final nx = relative ? x + next() : next();
            path.lineTo(nx, y);
            x = nx;
          }
        case 'V':
          {
            final ny = relative ? y + next() : next();
            path.lineTo(x, ny);
            y = ny;
          }
        case 'C':
          {
            final x1 = relative ? x + next() : next();
            final y1 = relative ? y + next() : next();
            final x2 = relative ? x + next() : next();
            final y2 = relative ? y + next() : next();
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            path.cubicTo(x1, y1, x2, y2, nx, ny);
            controlX = x2;
            controlY = y2;
            x = nx;
            y = ny;
          }
        case 'S':
          {
            // The first control point mirrors the previous curve's last one.
            final x1 = lastControlX == null ? x : 2 * x - lastControlX;
            final y1 = lastControlY == null ? y : 2 * y - lastControlY;
            final x2 = relative ? x + next() : next();
            final y2 = relative ? y + next() : next();
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            path.cubicTo(x1, y1, x2, y2, nx, ny);
            controlX = x2;
            controlY = y2;
            x = nx;
            y = ny;
          }
        case 'Q':
          {
            final x1 = relative ? x + next() : next();
            final y1 = relative ? y + next() : next();
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            path.quadraticBezierTo(x1, y1, nx, ny);
            x = nx;
            y = ny;
          }
        case 'A':
          {
            final rx = next();
            final ry = next();
            final rotation = next();
            final largeArc = next() != 0;
            final sweep = next() != 0;
            final nx = relative ? x + next() : next();
            final ny = relative ? y + next() : next();
            path.arcToPoint(
              Offset(nx, ny),
              radius: Radius.elliptical(rx, ry),
              rotation: rotation,
              largeArc: largeArc,
              clockwise: sweep,
            );
            x = nx;
            y = ny;
          }
        default:
          throw FormatException('Unsupported path command $command');
      }
      lastControlX = controlX;
      lastControlY = controlY;
      first = false;
    } while (hasNumber());
  }
  return path;
}