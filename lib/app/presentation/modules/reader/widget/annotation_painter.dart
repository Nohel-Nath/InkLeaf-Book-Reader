import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_path_parser.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// Draws the reader's marks on a page, and finds the mark under a finger.
///
/// Everything is measured against a page [Rect] and its width: a mark's
/// stroke width is "pixels on a page 360 wide", so it keeps its look on any
/// screen and grows with the zoom.
class AnnotationPainter {
  const AnnotationPainter._();

  static const double referenceWidth = 360;

  /// The marker is this many times thicker than the other tools.
  static const double markerBoost = 4;

  static const double noteSize = 28;

  /// Draws the marks of [page] (starting at 1) on [pageRect], then [live].
  static void paint(
    Canvas canvas,
    Rect pageRect, {
    required int page,
    required List<AnnotationEntity> marks,
    AnnotationEntity? live,
  }) {
    for (final mark in marks) {
      if (mark.page == page) _paintMark(canvas, pageRect, mark);
    }
    if (live != null && live.page == page) _paintMark(canvas, pageRect, live);
  }

  static double _unit(Rect r) => r.width / referenceWidth;

  static Offset _at(Rect r, InkPoint p) {
    return Offset(r.left + p.x * r.width, r.top + p.y * r.height);
  }

  static Color _colorOf(AnnotationEntity m) {
    return Color(0xFF000000 | m.color).withValues(alpha: m.opacity);
  }

  static double _widthOf(AnnotationEntity m, Rect r) {
    final boost = m.type == AnnotationType.marker ? markerBoost : 1;
    return m.strokeWidth * boost * _unit(r);
  }

  static Paint _stroke(AnnotationEntity m, Rect r) {
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = _widthOf(m, r)
      ..color = _colorOf(m)
      ..isAntiAlias = true;
  }

  static void _paintMark(Canvas canvas, Rect r, AnnotationEntity m) {
    if (m.points.isEmpty) return;
    switch (m.type) {
      case AnnotationType.highlight:
      case AnnotationType.underline:
      case AnnotationType.strike:
        _paintTextMark(canvas, r, m);
      case AnnotationType.pen:
      case AnnotationType.marker:
        _paintStroke(canvas, r, m);
      case AnnotationType.line:
      case AnnotationType.arrow:
        if (m.points.length < 2) return;
        _paintLine(canvas, r, m);
      case AnnotationType.rect:
        if (m.points.length < 2) return;
        canvas.drawRect(
          Rect.fromPoints(_at(r, m.points.first), _at(r, m.points.last)),
          _stroke(m, r),
        );
      case AnnotationType.circle:
        if (m.points.length < 2) return;
        canvas.drawOval(
          Rect.fromPoints(_at(r, m.points.first), _at(r, m.points.last)),
          _stroke(m, r),
        );
      case AnnotationType.note:
        _paintNote(canvas, r, m);
      case AnnotationType.textbox:
        _textPainter(m, r).paint(canvas, _at(r, m.points.first));
    }
    if (m.sync == AnnotationSync.failed) _paintRetryDot(canvas, r, m);
  }

  /// The lines of selected text a highlight, underline or strikethrough
  /// covers, as rectangles on the page (their corners come in pairs).
  static List<Rect> _textRects(Rect r, List<InkPoint> points) {
    return [
      for (var i = 0; i + 1 < points.length; i += 2)
        Rect.fromPoints(_at(r, points[i]), _at(r, points[i + 1])),
    ];
  }

  static void _paintTextMark(Canvas canvas, Rect r, AnnotationEntity m) {
    final u = _unit(r);
    final rects = _textRects(r, m.points);
    switch (m.type) {
      case AnnotationType.highlight:
        final fill = Paint()..color = _colorOf(m);
        for (final rect in rects) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                rect.inflate(0.6 * u), Radius.circular(2 * u),),
            fill,
          );
        }
      case AnnotationType.underline:
        final line = _stroke(m, r);
        for (final rect in rects) {
          final y = rect.bottom - 1 * u;
          canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), line);
        }
      case AnnotationType.strike:
        final line = _stroke(m, r);
        for (final rect in rects) {
          final y = rect.center.dy;
          canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), line);
        }
      default:
        break;
    }
  }

  // ------------------------------------------------------ voice pins

  /// The size of a voice note's pin, on a page [referenceWidth] wide.
  static const double pinSize = 28;

  static final List<Path> _micPaths = [
    for (final data in SvgIcons.mic.paths) parseSvgPath(data),
  ];

  /// The gap, in dp, kept between a pin and each edge of the Reader area.
  static const double pinEdgeGap = 2;

  /// How far a pin's centre must stay from each edge of the Reader area: the
  /// pin's radius plus [pinEdgeGap], so the pin itself never gets closer than
  /// 2dp to an edge.
  static double pinInset(Rect pageRect) =>
      pinSize * _unit(pageRect) / 2 + pinEdgeGap;

  /// Where the pin of [note] is on screen. A pin is pinned to the page, so it
  /// moves with the page content, and may sit in the space around the page.
  ///
  /// [pageRect] is the page at 100% zoom; with [zoom] the position follows the
  /// zoomed page (a pin keeps its size however far the page is zoomed). With
  /// [bounds] (the whole Reader area) the centre is kept inside it, with
  /// [pinEdgeGap] to spare, so a pin can never end up out of sight.
  static Offset pinCenter(
    Rect pageRect,
    VoiceNoteEntity note, {
    Rect? bounds,
    PageZoom? zoom,
  }) {
    var center = Offset(
      pageRect.left + note.anchorX * pageRect.width,
      pageRect.top + note.anchorY * pageRect.height,
    );
    if (zoom != null) center = zoom.offset + center * zoom.scale;
    if (bounds == null) return center;
    final inset = pinInset(pageRect);
    final room = bounds.deflate(inset);
    if (room.isEmpty) return center;
    return Offset(
      center.dx.clamp(room.left, room.right).toDouble(),
      center.dy.clamp(room.top, room.bottom).toDouble(),
    );
  }

  /// Draws a round mic pin for each voice note of [page] (starting at 1).
  ///
  /// [pulse] runs from 0 to 1 over and over. A pin at rest breathes out a soft
  /// ring with it. The note loaded in the player, [activeId], gets a steady
  /// ring, and while it is [playing] it also swells a little and sends out
  /// ripples. The pin being dragged, [liftedId], gets a deeper shadow, as if
  /// picked up.
  static void paintVoicePins(
    Canvas canvas,
    Rect pageRect, {
    required int page,
    required List<VoiceNoteEntity> notes,
    String? activeId,
    double pulse = 0,
    bool playing = false,
    String? liftedId,
    Rect? bounds,
    PageZoom? zoom,
  }) {
    final u = _unit(pageRect);
    final baseRadius = pinSize * u / 2;
    for (final note in notes) {
      if (note.page != page) continue;
      final center = pinCenter(pageRect, note, bounds: bounds, zoom: zoom);
      final isActive = note.id == activeId;
      final isPlaying = isActive && playing;
      final isLifted = note.id == liftedId;
      final faded = note.sync == VoiceSync.uploading;

      // The pin keeps its size when lifted (a bigger pin would reach past the
      // 2dp gap at the edge); the deeper shadow shows it is picked up. The
      // swell of a playing pin is under a dp.
      var radius = baseRadius;
      if (isPlaying) radius *= 1 + 0.06 * math.sin(pulse * 2 * math.pi);

      // Ripples: a playing pin sends two out, a pin at rest one soft one.
      final ripple = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * u;
      if (isPlaying) {
        for (final phase in const [0.0, 0.5]) {
          final t = (pulse + phase) % 1;
          ripple.color =
              const Color(0xFF2C8E98).withValues(alpha: 0.5 * (1 - t));
          canvas.drawCircle(center, radius + (3 + 16 * t) * u, ripple);
        }
      } else if (!isLifted) {
        ripple.color =
            const Color(0xFF2C8E98).withValues(alpha: 0.3 * (1 - pulse));
        canvas.drawCircle(center, radius + (4 + 7 * pulse) * u, ripple);
      }

      canvas.drawCircle(
        center + Offset(0, (isLifted ? 7 : 3) * u),
        radius,
        Paint()
          ..color = Color(isLifted ? 0x66143C5A : 0x4D143C5A)
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, (isLifted ? 6 : 3) * u),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = ui.Gradient.linear(
            center - Offset(radius, radius),
            center + Offset(radius, radius),
            [
              const Color(0xFF4FCFA8).withValues(alpha: faded ? 0.6 : 1),
              const Color(0xFF2C8E98).withValues(alpha: faded ? 0.6 : 1),
              const Color(0xFF2E3B88).withValues(alpha: faded ? 0.6 : 1),
            ],
            const [0, 0.55, 1],
          ),
      );
      // A steady ring around the pin: stronger for the one in the player.
      canvas.drawCircle(
        center,
        radius + 4 * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isActive ? 3 : 2) * u
          ..color = const Color(0xFF2C8E98).withValues(
            alpha: isActive ? 0.8 : 0.22,
          ),
      );

      // The mic glyph, drawn from the 24 x 24 icon.
      final glyph = 14 * u * (radius / baseRadius);
      canvas.save();
      canvas.translate(center.dx - glyph / 2, center.dy - glyph / 2);
      canvas.scale(glyph / 24);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white;
      for (final path in _micPaths) {
        canvas.drawPath(path, stroke);
      }
      canvas.restore();

      if (note.sync == VoiceSync.failed) {
        final badge = center + Offset(radius * 0.8, -radius * 0.8);
        canvas.drawCircle(badge, 7 * u, Paint()..color = Colors.white);
        canvas.drawCircle(badge, 5 * u, Paint()..color = dangerColor);
      }
    }
  }

  /// The tint over text the reader is selecting, before it becomes a mark.
  static void paintSelection(
    Canvas canvas,
    Rect pageRect,
    List<InkPoint> points,
  ) {
    final u = _unit(pageRect);
    final fill = Paint()..color = const Color(0x553BB59A);
    for (final rect in _textRects(pageRect, points)) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(0.6 * u), Radius.circular(2 * u)),
        fill,
      );
    }
  }

  static void _paintStroke(Canvas canvas, Rect r, AnnotationEntity m) {
    final points = [for (final p in m.points) _at(r, p)];
    final paint = _stroke(m, r);
    if (points.length == 1) {
      canvas.drawCircle(
        points.first,
        paint.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }
    // One path, so a see-through marker does not darken where it crosses
    // itself; curved through the midpoints so it is smooth.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = Offset.lerp(points[i], points[i + 1], 0.5)!;
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(path, paint);
  }

  static void _paintLine(Canvas canvas, Rect r, AnnotationEntity m) {
    final a = _at(r, m.points.first);
    final b = _at(r, m.points.last);
    final paint = _stroke(m, r);
    canvas.drawLine(a, b, paint);
    if (m.type != AnnotationType.arrow) return;
    final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final head = math.max(10 * _unit(r), paint.strokeWidth * 4);
    for (final side in const [-1, 1]) {
      final theta = angle + math.pi + side * 0.5;
      canvas.drawLine(
        b,
        b + Offset(math.cos(theta), math.sin(theta)) * head,
        paint,
      );
    }
  }

  static void _paintNote(Canvas canvas, Rect r, AnnotationEntity m) {
    final u = _unit(r);
    final box = Rect.fromCenter(
      center: _at(r, m.points.first),
      width: noteSize * u,
      height: noteSize * u,
    );
    final shape = RRect.fromRectAndRadius(box, Radius.circular(6 * u));
    canvas.drawRRect(
      shape.shift(Offset(0, 3 * u)),
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * u),
    );
    canvas.drawRRect(shape, Paint()..color = stickyNote);
    final line = Paint()
      ..color = stickyNoteInk
      ..strokeWidth = 1.6 * u
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = box.top + (9 + i * 6) * u;
      final end = box.right - (i == 2 ? 12 : 6) * u;
      canvas.drawLine(Offset(box.left + 6 * u, y), Offset(end, y), line);
    }
  }

  static TextPainter _textPainter(AnnotationEntity m, Rect r) {
    final u = _unit(r);
    final at = _at(r, m.points.first);
    final maxWidth = math.max(48 * u, r.right - at.dx - 4 * u);
    return TextPainter(
      text: TextSpan(
        text: m.text ?? '',
        style: TextStyle(
          fontFamily: 'Caveat',
          fontSize: (10 + m.strokeWidth * 2) * u,
          height: 1.1,
          color: _colorOf(m),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
  }

  /// A small red dot on a mark that could not be saved.
  static void _paintRetryDot(Canvas canvas, Rect r, AnnotationEntity m) {
    final u = _unit(r);
    final at = _at(r, m.points.first);
    canvas.drawCircle(at, 7 * u, Paint()..color = Colors.white);
    canvas.drawCircle(at, 5 * u, Paint()..color = dangerColor);
  }

  // ------------------------------------------------------ hit testing

  /// True when [point] (in the same pixels as [pageRect]) is on [m], give or
  /// take [slop]. Rectangles and circles are hit on their outline only, so
  /// tapping the text inside one does not erase it.
  static bool hits(
      AnnotationEntity m, Rect pageRect, Offset point, double slop,) {
    if (m.points.isEmpty) return false;
    final u = _unit(pageRect);
    final first = _at(pageRect, m.points.first);
    final last = _at(pageRect, m.points.last);
    final reach = slop + _widthOf(m, pageRect) / 2;
    switch (m.type) {
      case AnnotationType.highlight:
      case AnnotationType.underline:
      case AnnotationType.strike:
        return _textRects(pageRect, m.points)
            .any((rect) => rect.inflate(slop).contains(point));
      case AnnotationType.pen:
      case AnnotationType.marker:
        if (m.points.length == 1) return (first - point).distance <= reach;
        for (var i = 0; i < m.points.length - 1; i++) {
          final a = _at(pageRect, m.points[i]);
          final b = _at(pageRect, m.points[i + 1]);
          if (_distanceToSegment(point, a, b) <= reach) return true;
        }
        return false;
      case AnnotationType.line:
      case AnnotationType.arrow:
        return m.points.length > 1 &&
            _distanceToSegment(point, first, last) <= reach;
      case AnnotationType.rect:
        if (m.points.length < 2) return false;
        final box = Rect.fromPoints(first, last);
        return box.inflate(reach).contains(point) &&
            !box.deflate(reach).contains(point);
      case AnnotationType.circle:
        if (m.points.length < 2) return false;
        final box = Rect.fromPoints(first, last);
        final rx = box.width / 2;
        final ry = box.height / 2;
        if (rx < 1 || ry < 1) return box.inflate(reach).contains(point);
        final nx = (point.dx - box.center.dx) / rx;
        final ny = (point.dy - box.center.dy) / ry;
        final d = math.sqrt(nx * nx + ny * ny);
        return (d - 1).abs() * math.min(rx, ry) <= reach;
      case AnnotationType.note:
        return Rect.fromCenter(
          center: first,
          width: noteSize * u,
          height: noteSize * u,
        ).inflate(slop).contains(point);
      case AnnotationType.textbox:
        final size = _textPainter(m, pageRect).size;
        return (first & size).inflate(slop).contains(point);
    }
  }

  static double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lengthSquared == 0) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / lengthSquared)
        .clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }
}
