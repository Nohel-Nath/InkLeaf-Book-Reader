import 'package:flutter/material.dart';

enum StrokeIcons {
  back,
  mail,
  key,
  user,
  eye,
  eyeOff,
  logout,
  shield,
  upload,
  flag,
  chevronRight,
  openBook,
  home,
  library,
  globe,
  edit,
  trash,
  image,
  camera,
  book,
  feather,
  clock,
  file,
  check,
  lock,
  search,
  more,
  help,
}

/// Line icons drawn on a 24x24 grid with a round 1.8 stroke, matching the
/// icon set used in the design.
class StrokeIcon extends StatelessWidget {
  final StrokeIcons icon;
  final double size;
  final Color color;
  final double strokeWidth;

  const StrokeIcon(
    this.icon, {
    required this.color,
    this.size = 20,
    this.strokeWidth = 1.8,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _StrokeIconPainter(icon, color, strokeWidth),
    );
  }
}

class _StrokeIconPainter extends CustomPainter {
  final StrokeIcons icon;
  final Color color;
  final double strokeWidth;

  const _StrokeIconPainter(this.icon, this.color, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    switch (icon) {
      case StrokeIcons.back:
        canvas.drawPath(
          Path()
            ..moveTo(15, 18)
            ..lineTo(9, 12)
            ..lineTo(15, 6),
          paint,
        );
      case StrokeIcons.mail:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5, 18, 14),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 7)
            ..lineTo(12, 13)
            ..lineTo(21, 7),
          paint,
        );
      case StrokeIcons.key:
        canvas.drawCircle(const Offset(8, 15), 4, paint);
        canvas.drawPath(
          Path()
            ..moveTo(11, 12)
            ..lineTo(20, 3)
            ..moveTo(17, 6)
            ..lineTo(20, 9),
          paint,
        );
      case StrokeIcons.user:
        canvas.drawCircle(const Offset(12, 8), 4, paint);
        canvas.drawPath(
          Path()
            ..moveTo(4, 21)
            ..cubicTo(5.5, 17, 8.5, 15, 12, 15)
            ..cubicTo(15.5, 15, 18.5, 17, 20, 21),
          paint,
        );
      case StrokeIcons.logout:
        canvas.drawPath(
          Path()
            ..moveTo(15, 4)
            ..lineTo(19, 4)
            ..lineTo(19, 20)
            ..lineTo(15, 20)
            ..moveTo(10, 8)
            ..lineTo(6, 12)
            ..lineTo(10, 16)
            ..moveTo(6, 12)
            ..lineTo(17, 12),
          paint,
        );
      case StrokeIcons.shield:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..lineTo(20, 6)
            ..lineTo(20, 12)
            ..cubicTo(20, 16.5, 16.6, 20.2, 12, 21)
            ..cubicTo(7.4, 20.2, 4, 16.5, 4, 12)
            ..lineTo(4, 6)
            ..close()
            ..moveTo(9, 12)
            ..lineTo(11, 14)
            ..lineTo(15, 10),
          paint,
        );
      case StrokeIcons.upload:
        canvas.drawPath(
          Path()
            ..moveTo(12, 15)
            ..lineTo(12, 4)
            ..moveTo(7, 9)
            ..lineTo(12, 4)
            ..lineTo(17, 9)
            ..moveTo(4, 15)
            ..lineTo(4, 19)
            ..quadraticBezierTo(4, 20, 5, 20)
            ..lineTo(19, 20)
            ..quadraticBezierTo(20, 20, 20, 19)
            ..lineTo(20, 15),
          paint,
        );
      case StrokeIcons.flag:
        canvas.drawPath(
          Path()
            ..moveTo(5, 21)
            ..lineTo(5, 4)
            ..lineTo(16, 4)
            ..lineTo(14, 8)
            ..lineTo(16, 12)
            ..lineTo(5, 12),
          paint,
        );
      case StrokeIcons.chevronRight:
        canvas.drawPath(
          Path()
            ..moveTo(9, 18)
            ..lineTo(15, 12)
            ..lineTo(9, 6),
          paint,
        );
      case StrokeIcons.openBook:
        canvas.drawPath(
          Path()
            ..moveTo(12, 6)
            ..cubicTo(10, 4.5, 7, 4, 4, 4.5)
            ..lineTo(4, 17.5)
            ..cubicTo(7, 17, 10, 17.5, 12, 19)
            ..cubicTo(14, 17.5, 17, 17, 20, 17.5)
            ..lineTo(20, 4.5)
            ..cubicTo(17, 4, 14, 4.5, 12, 6)
            ..close()
            ..moveTo(12, 6)
            ..lineTo(12, 19),
          paint,
        );
      case StrokeIcons.home:
        canvas.drawPath(
          Path()
            ..moveTo(3, 11)
            ..lineTo(12, 4)
            ..lineTo(21, 11)
            ..moveTo(5, 10)
            ..lineTo(5, 20)
            ..lineTo(19, 20)
            ..lineTo(19, 10),
          paint,
        );
      case StrokeIcons.library:
        canvas.drawPath(
          Path()
            ..addRect(const Rect.fromLTWH(4, 4, 4, 16))
            ..addRect(const Rect.fromLTWH(10, 4, 4, 16))
            ..moveTo(15.5, 5.2)
            ..lineTo(18.9, 4.3)
            ..lineTo(22.2, 19.7)
            ..lineTo(18.8, 20.6)
            ..close(),
          paint,
        );
      case StrokeIcons.globe:
        canvas.drawCircle(const Offset(12, 12), 9, paint);
        canvas.drawPath(
          Path()
            ..moveTo(3, 12)
            ..lineTo(21, 12)
            ..moveTo(12, 3)
            ..cubicTo(15, 6.5, 15, 17.5, 12, 21)
            ..moveTo(12, 3)
            ..cubicTo(9, 6.5, 9, 17.5, 12, 21),
          paint,
        );
      case StrokeIcons.edit:
        canvas.drawPath(
          Path()
            ..moveTo(4, 20)
            ..lineTo(8, 20)
            ..lineTo(19, 9)
            ..lineTo(15, 5)
            ..lineTo(4, 16)
            ..close(),
          paint,
        );
      case StrokeIcons.trash:
        canvas.drawPath(
          Path()
            ..moveTo(4, 7)
            ..lineTo(20, 7)
            ..moveTo(10, 11)
            ..lineTo(10, 17)
            ..moveTo(14, 11)
            ..lineTo(14, 17)
            ..moveTo(6, 7)
            ..lineTo(7, 20)
            ..lineTo(17, 20)
            ..lineTo(18, 7)
            ..moveTo(9, 7)
            ..lineTo(9, 4)
            ..lineTo(15, 4)
            ..lineTo(15, 7),
          paint,
        );
      case StrokeIcons.image:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4, 18, 16),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawCircle(const Offset(9, 9.5), 1.8, paint);
        canvas.drawPath(
          Path()
            ..moveTo(21, 16)
            ..lineTo(16.5, 11.5)
            ..lineTo(6, 20),
          paint,
        );
      case StrokeIcons.camera:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 7, 18, 13),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawCircle(const Offset(12, 13.5), 3.5, paint);
        canvas.drawPath(
          Path()
            ..moveTo(8, 7)
            ..lineTo(9.5, 4.5)
            ..lineTo(14.5, 4.5)
            ..lineTo(16, 7),
          paint,
        );
      case StrokeIcons.book:
        canvas.drawPath(
          Path()
            ..moveTo(4, 5)
            ..quadraticBezierTo(4, 3, 6, 3)
            ..lineTo(19, 3)
            ..lineTo(19, 19)
            ..lineTo(6, 19)
            ..quadraticBezierTo(4, 19, 4, 21)
            ..close()
            ..moveTo(4, 19)
            ..lineTo(4, 5),
          paint,
        );
      case StrokeIcons.feather:
        canvas.drawPath(
          Path()
            ..moveTo(20, 4)
            ..cubicTo(14, 4, 8, 8, 7, 15)
            ..lineTo(4, 20)
            ..moveTo(7, 15)
            ..lineTo(13, 15)
            ..lineTo(17, 11),
          paint,
        );
      case StrokeIcons.clock:
        canvas.drawCircle(const Offset(12, 12), 9, paint);
        canvas.drawPath(
          Path()
            ..moveTo(12, 7)
            ..lineTo(12, 12)
            ..lineTo(15, 14),
          paint,
        );
      case StrokeIcons.file:
        canvas.drawPath(
          Path()
            ..moveTo(6, 3)
            ..lineTo(14, 3)
            ..lineTo(19, 8)
            ..lineTo(19, 21)
            ..lineTo(6, 21)
            ..close()
            ..moveTo(14, 3)
            ..lineTo(14, 8)
            ..lineTo(19, 8),
          paint,
        );
      case StrokeIcons.check:
        canvas.drawPath(
          Path()
            ..moveTo(5, 12.5)
            ..lineTo(9.5, 17)
            ..lineTo(19, 7),
          paint,
        );
      case StrokeIcons.search:
        canvas.drawCircle(const Offset(11, 11), 7, paint);
        canvas.drawPath(
          Path()
            ..moveTo(20, 20)
            ..lineTo(16.5, 16.5),
          paint,
        );
      case StrokeIcons.more:
        // Three filled dots, one above the other.
        final dot = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        for (final y in const [5.0, 12.0, 19.0]) {
          canvas.drawCircle(Offset(12, y), 1.4, dot);
        }
      case StrokeIcons.help:
        // A circle with a question mark.
        canvas.drawCircle(const Offset(12, 12), 9, paint);
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 9.5)
            ..arcToPoint(
              const Offset(14.5, 9.5),
              radius: const Radius.circular(2.5),
            )
            ..cubicTo(14.5, 11.5, 12, 11.7, 12, 13.5),
          paint,
        );
        canvas.drawCircle(
          const Offset(12, 17),
          0.6,
          Paint()
            ..style = PaintingStyle.fill
            ..color = color,
        );
      case StrokeIcons.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 11, 14, 10),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8, 11)
            ..lineTo(8, 8)
            ..arcToPoint(
              const Offset(16, 8),
              radius: const Radius.circular(4),
            )
            ..lineTo(16, 11),
          paint,
        );
      case StrokeIcons.eye:
      case StrokeIcons.eyeOff:
        canvas.drawPath(
          Path()
            ..moveTo(2, 12)
            ..cubicTo(2, 12, 5.5, 5, 12, 5)
            ..cubicTo(18.5, 5, 22, 12, 22, 12)
            ..cubicTo(22, 12, 18.5, 19, 12, 19)
            ..cubicTo(5.5, 19, 2, 12, 2, 12)
            ..close(),
          paint,
        );
        canvas.drawCircle(const Offset(12, 12), 3, paint);
        if (icon == StrokeIcons.eyeOff) {
          canvas.drawLine(const Offset(4, 4), const Offset(20, 20), paint);
        }
    }
  }

  @override
  bool shouldRepaint(_StrokeIconPainter oldDelegate) {
    return oldDelegate.icon != icon ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
