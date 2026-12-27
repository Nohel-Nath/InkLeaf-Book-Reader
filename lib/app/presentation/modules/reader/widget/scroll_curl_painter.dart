import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/scroll_curl_layout.dart';

/// Draws the column of pages. While the reader is scrolling fast, the pages
/// roll over a cylinder at the top and bottom edges: they foreshorten, darken,
/// and then show the back of the paper (the text faintly through it). When
/// scrolling slows the pages lie flat again.
class ScrollCurlPainter extends CustomPainter {
  /// The roll radius at full strength, in logical pixels.
  static const double _maxRadius = 90;

  /// How tall each slice of a rolled page is, in logical pixels. Smaller is
  /// smoother and costs more.
  static const double _rowStep = 5;

  final DataState<ScrollCurlLayout?> layoutState;
  final DataState<Map<int, ui.Image>> imagesState;
  final DataState<double> scrollState;
  final DataState<double> strengthState;

  ScrollCurlPainter({
    required this.layoutState,
    required this.imagesState,
    required this.scrollState,
    required this.strengthState,
  }) : super(
          repaint: Listenable.merge([
            layoutState,
            imagesState,
            scrollState,
            strengthState,
          ]),
        );

  @override
  void paint(Canvas canvas, Size size) {
    final layout = layoutState.value;
    if (layout == null) return;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final offset = scrollState.value;
    final radius = _maxRadius * strengthState.value;
    final edges = RollEdges(viewHeight: size.height, radius: radius);
    final (first, last) = layout.visibleRange(
      offset,
      size.height,
      edges.active ? radius * 3.3 : 0,
    );
    final left = (size.width - layout.pageWidth) / 2;

    for (var i = first; i <= last; i++) {
      final image = imagesState.value[i];
      final top = layout.pageTop(i) - offset;
      if (edges.active) {
        if (image != null) _drawRolled(canvas, image, left, top, layout, edges);
      } else {
        _drawFlat(canvas, image, left, top, layout, size.height);
      }
    }
    canvas.restore();
  }

  void _drawFlat(
    Canvas canvas,
    ui.Image? image,
    double left,
    double top,
    ScrollCurlLayout layout,
    double viewHeight,
  ) {
    final rect = Rect.fromLTWH(left, top, layout.pageWidth, layout.pageHeight);
    if (rect.bottom < 0 || rect.top > viewHeight) return;
    if (image == null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        Paint()..color = Colors.white,
      );
      return;
    }
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _drawRolled(
    Canvas canvas,
    ui.Image image,
    double left,
    double top,
    ScrollCurlLayout layout,
    RollEdges edges,
  ) {
    final height = layout.pageHeight;
    final rows = (height / _rowStep).ceil();
    final local = List<double>.generate(
      rows + 1,
      (j) => math.min(j * _rowStep, height),
    );
    final points = [for (final y in local) edges.map(top + y)];
    if (points.every((p) => p.hidden)) return;

    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
    );
    final paint = Paint()..shader = shader;
    // The front of the paper first, then the back over it.
    _drawRuns(canvas, image, paint, left, layout, local, points, back: false);
    _drawRuns(canvas, image, paint, left, layout, local, points, back: true);
    shader.dispose();
  }

  /// Draws every unbroken stretch of rows that show the front (or the back)
  /// of the paper.
  void _drawRuns(
    Canvas canvas,
    ui.Image image,
    Paint paint,
    double left,
    ScrollCurlLayout layout,
    List<double> local,
    List<RolledPoint> points, {
    required bool back,
  }) {
    bool inRun(int k) => !points[k].hidden && points[k].isBack == back;

    var j = 0;
    while (j < points.length) {
      if (!inRun(j)) {
        j++;
        continue;
      }
      var end = j;
      while (end + 1 < points.length && inRun(end + 1)) {
        end++;
      }
      // Reach one row into the neighbouring stretch so no seam shows.
      final from = (j > 0 && !points[j - 1].hidden) ? j - 1 : j;
      final to =
          (end + 1 < points.length && !points[end + 1].hidden) ? end + 1 : end;
      _drawStrip(
        canvas,
        image,
        paint,
        left,
        layout,
        local,
        points,
        from,
        to,
        back,
      );
      j = end + 1;
    }
  }

  void _drawStrip(
    Canvas canvas,
    ui.Image image,
    Paint paint,
    double left,
    ScrollCurlLayout layout,
    List<double> local,
    List<RolledPoint> points,
    int from,
    int to,
    bool back,
  ) {
    if (to - from < 1) return;
    final right = left + layout.pageWidth;
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();

    final positions = <Offset>[];
    final textures = <Offset>[];
    final shades = <Color>[];
    for (var k = from; k <= to; k++) {
      final p = points[k];
      final v = local[k] / layout.pageHeight * imageHeight;
      // Darker where the paper turns away, lighter as it comes back round.
      final light = p.isBack ? -math.cos(p.angle) : math.cos(p.angle);
      final gray = ((0.62 + 0.38 * light) * 255).round().clamp(0, 255);
      final shade = Color.fromARGB(255, gray, gray, gray);
      positions
        ..add(Offset(left, p.y))
        ..add(Offset(right, p.y));
      textures
        ..add(Offset(0, v))
        ..add(Offset(imageWidth, v));
      shades
        ..add(shade)
        ..add(shade);
    }

    final page = ui.Vertices(
      ui.VertexMode.triangleStrip,
      positions,
      textureCoordinates: textures,
      colors: shades,
    );
    canvas.drawVertices(page, BlendMode.modulate, paint);
    page.dispose();

    if (back) {
      // A pale sheet, so the text only shows faintly through the back of the
      // paper.
      const veil = Color(0x8CFFFFFF);
      final sheet = ui.Vertices(
        ui.VertexMode.triangleStrip,
        positions,
        colors: List<Color>.filled(positions.length, veil),
      );
      canvas.drawVertices(sheet, BlendMode.srcOver, Paint());
      sheet.dispose();
    }
  }

  @override
  bool shouldRepaint(ScrollCurlPainter oldDelegate) => true;
}
