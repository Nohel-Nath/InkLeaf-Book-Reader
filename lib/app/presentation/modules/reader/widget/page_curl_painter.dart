import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_curl_geometry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_ink_geometry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_selection.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/annotation_painter.dart';

/// Draws a page, or a page being peeled off the one below it like a paper
/// page: the lifted part folds over, shows the back of the paper (the text
/// faintly through it), and casts soft shadows. The reader's marks are drawn
/// on the page, so they turn and zoom with it.
class PageCurlPainter extends CustomPainter {
  static const double _radius = 12;

  final DataState<int> pageIndex;
  final DataState<Map<int, ui.Image>> images;
  final DataState<CurlState?> curl;
  final DataState<PageZoom> view;
  final DataState<ZoomTile?> tile;

  /// The reader's marks and the one being drawn, or null for no marks.
  final DataState<List<AnnotationEntity>>? annotations;
  final DataState<AnnotationEntity?>? liveMark;

  /// The text the reader is selecting, or null for none.
  final DataState<PageSelection?>? selection;

  /// The reader's voice notes (drawn as pins), and the one in the player.
  final DataState<List<VoiceNoteEntity>>? voiceNotes;
  final DataState<String?>? activeVoiceId;

  /// Whether the note in the player is playing, and which pin is being
  /// dragged.
  final DataState<bool>? voicePlaying;
  final DataState<String?>? liftedVoiceId;

  /// Runs from 0 to 1 over and over to animate the pins, or null for still
  /// pins.
  final Animation<double>? pinPulse;

  /// The size of a page of the PDF (width, height), by 0-based index.
  final Size Function(int index)? pageSizeOf;

  PageCurlPainter({
    required this.pageIndex,
    required this.images,
    required this.curl,
    required this.view,
    required this.tile,
    this.annotations,
    this.liveMark,
    this.selection,
    this.voiceNotes,
    this.activeVoiceId,
    this.voicePlaying,
    this.liftedVoiceId,
    this.pinPulse,
    this.pageSizeOf,
  }) : super(
          repaint: Listenable.merge(
            [
              pageIndex,
              images,
              curl,
              view,
              tile,
              annotations,
              liveMark,
              selection,
              voiceNotes,
              activeVoiceId,
              voicePlaying,
              liftedVoiceId,
              pinPulse,
            ],
          ),
        );

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(_radius)),
    );

    final state = curl.value;
    if (state == null) {
      final zoom = view.value;
      if (zoom.isZoomed) {
        _drawZoomed(canvas, rect, zoom);
      } else {
        _drawPage(
          canvas,
          rect,
          images.value[pageIndex.value],
          pageIndex.value,
        );
      }
      canvas.restore();
      return;
    }

    final top = images.value[state.topIndex];
    _drawPage(canvas, rect, images.value[state.underIndex], state.underIndex);

    final fold = CurlFold.from(state.corner, state.point);
    if (fold == null) {
      _drawPage(canvas, rect, top, state.topIndex);
      canvas.restore();
      return;
    }

    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ];
    final stationary = Path()
      ..addPolygon(fold.clip(corners, stationary: true), true);
    final lifted = fold.clip(corners, stationary: false);
    final uncovered = Path()..addPolygon(lifted, true);
    final flap = Path()
      ..addPolygon(lifted.map(fold.reflect).toList(growable: false), true);

    // The lifted page casts a soft shadow on the page it uncovers.
    canvas.save();
    canvas.clipPath(uncovered);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          fold.mid,
          fold.mid - fold.dir * 46,
          const [Color(0x40000000), Color(0x00000000)],
        ),
    );
    canvas.restore();

    // The part of the page that stays, with the shadow of the flap on it.
    canvas.save();
    canvas.clipPath(stationary);
    _drawPage(canvas, rect, top, state.topIndex);
    canvas.drawPath(
      flap,
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.restore();

    // The back of the lifted part: the page mirrored, with a pale sheet over
    // it so the text only shows faintly, like paper held up to the light.
    canvas.save();
    canvas.clipPath(flap);
    canvas.save();
    canvas.transform(fold.reflectionMatrix);
    _drawPage(canvas, rect, top, state.topIndex);
    canvas.drawRect(rect, Paint()..color = const Color(0xB8FFFFFF));
    canvas.restore();
    // The paper bends around the crease, so it is darker there.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          fold.mid,
          fold.mid + fold.dir * 34,
          const [Color(0x59000000), Color(0x00000000)],
        ),
    );
    canvas.restore();

    canvas.restore();
  }

  /// The zoomed page: the sharp picture of exactly what is on screen once it
  /// is ready, and until then the 100% picture stretched to the zoom.
  void _drawZoomed(Canvas canvas, Rect rect, PageZoom zoom) {
    final sharp = tile.value;
    if (sharp != null && sharp.matches(pageIndex.value, zoom)) {
      canvas.drawImageRect(
        sharp.image,
        Rect.fromLTWH(
          0,
          0,
          sharp.image.width.toDouble(),
          sharp.image.height.toDouble(),
        ),
        rect,
        Paint()..filterQuality = FilterQuality.medium,
      );
      // The sharp picture has no marks in it: draw them with the same zoom.
      canvas.save();
      canvas.translate(zoom.offset.dx, zoom.offset.dy);
      canvas.scale(zoom.scale);
      _drawMarks(canvas, rect, pageIndex.value, withPins: false);
      canvas.restore();
      _drawPins(canvas, rect, pageIndex.value, zoom);
      return;
    }
    canvas.save();
    canvas.translate(zoom.offset.dx, zoom.offset.dy);
    canvas.scale(zoom.scale);
    _drawPage(
      canvas,
      rect,
      images.value[pageIndex.value],
      pageIndex.value,
      withPins: false,
    );
    canvas.restore();
    _drawPins(canvas, rect, pageIndex.value, zoom);
  }

  /// The voice pins of a zoomed page. They are drawn after the zoom is undone,
  /// at their normal size, so a pin never grows with the zoom and stays the
  /// same distance inside the Reader area.
  void _drawPins(Canvas canvas, Rect rect, int index, PageZoom zoom) {
    final sizeOf = pageSizeOf;
    final voices = voiceNotes?.value;
    if (sizeOf == null || voices == null) return;
    if (!voices.any((v) => v.page == index + 1)) return;
    final page = sizeOf(index);
    final pageRect =
        PageInkGeometry.pageRect(rect.size, page.width, page.height)
            .shift(rect.topLeft);
    AnnotationPainter.paintVoicePins(
      canvas,
      pageRect,
      page: index + 1,
      notes: voices,
      activeId: activeVoiceId?.value,
      pulse: pinPulse?.value ?? 0,
      playing: voicePlaying?.value ?? false,
      liftedId: liftedVoiceId?.value,
      bounds: rect,
      zoom: zoom,
    );
  }

  void _drawPage(
    Canvas canvas,
    Rect rect,
    ui.Image? image,
    int index, {
    bool withPins = true,
  }) {
    if (image == null) {
      canvas.drawRect(rect, Paint()..color = Colors.white);
      return;
    }
    // The card is white. The whole page is drawn inside it, as large as it
    // can be without being trimmed, and centred; if its shape differs from
    // the card's, the rest of the card stays white.
    canvas.drawRect(rect, Paint()..color = Colors.white);
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted =
        applyBoxFit(BoxFit.contain, imageSize, rect.size).destination;
    canvas.drawImageRect(
      image,
      Offset.zero & imageSize,
      Alignment.center.inscribe(fitted, rect),
      Paint()..filterQuality = FilterQuality.medium,
    );
    _drawMarks(canvas, rect, index, withPins: withPins);
  }

  /// The reader's marks on page [index] (0-based), at 100% zoom. Without
  /// [withPins] the voice pins are left out (a zoomed page draws them itself).
  void _drawMarks(Canvas canvas, Rect rect, int index, {bool withPins = true}) {
    final sizeOf = pageSizeOf;
    final list = annotations?.value;
    final live = liveMark?.value;
    final selected = selection?.value;
    final selectedOnPage =
        selected != null && selected.page == index + 1 ? selected : null;
    final hasSelection = selectedOnPage != null;
    final voices = voiceNotes?.value;
    final hasVoices =
        withPins && voices != null && voices.any((v) => v.page == index + 1);
    if (sizeOf == null ||
        ((list == null || list.isEmpty) &&
            live == null &&
            !hasSelection &&
            !hasVoices)) {
      return;
    }
    final page = sizeOf(index);
    final pageRect =
        PageInkGeometry.pageRect(rect.size, page.width, page.height)
            .shift(rect.topLeft);
    AnnotationPainter.paint(
      canvas,
      pageRect,
      page: index + 1,
      marks: list ?? const [],
      live: live,
    );
    if (selectedOnPage != null) {
      AnnotationPainter.paintSelection(canvas, pageRect, selectedOnPage.points);
    }
    if (voices != null && hasVoices) {
      AnnotationPainter.paintVoicePins(
        canvas,
        pageRect,
        page: index + 1,
        notes: voices,
        activeId: activeVoiceId?.value,
        pulse: pinPulse?.value ?? 0,
        playing: voicePlaying?.value ?? false,
        liftedId: liftedVoiceId?.value,
        bounds: rect,
      );
    }
  }

  @override
  bool shouldRepaint(PageCurlPainter oldDelegate) => true;
}
