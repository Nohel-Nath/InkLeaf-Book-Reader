import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/draw_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/selection_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_notes_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/annotation_painter.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// A tap is a quick touch that hardly moves.
const Duration _tapLimit = Duration(milliseconds: 400);
const double _tapSlop = 14;

/// How long a finger rests on the text before a selection starts.
const Duration _longPress = Duration(milliseconds: 500);

/// How close a touch must be to a voice pin's centre to hit it, in pixels.
const double _pinReach = 24;

/// Scroll mode: the pages in one column that scrolls like any other list, with
/// no page-turn animation. The previous and next buttons and the seekbar move
/// the column, and pinching or the Zoom button zooms it.
///
/// Text can be selected (long press, then drag) and marked, saved marks are
/// shown, and voice notes work: pins show on their page, a tap plays one, a
/// drag moves one, and a tap places a new one. In draw mode one finger draws
/// (a mark belongs to the page it began on) and two fingers still zoom and
/// move the column.
class ReaderScrollView extends StatefulWidget {
  final String filePath;

  /// Called with the number of pages once the PDF is open.
  final ValueChanged<int> onReady;

  /// Called with the page number (starting at 1) when the page changes.
  final ValueChanged<int?> onPageChanged;

  /// Called when the PDF could not be opened.
  final VoidCallback onFailed;

  /// The zoom the reader asked for, in percent.
  final DataState<int> zoom;

  /// Called with the zoom in percent when a pinch changes it.
  final ValueChanged<int> onZoomChanged;

  /// The page the controls (previous, next, seekbar) asked for.
  final DataState<PageRequest?> pageRequest;

  /// The reader's marks, shown on the pages, and the pen for drawing new ones.
  final DrawViewModel? draw;

  /// Text selection, or null for none.
  final SelectionViewModel? selection;

  /// Voice notes, or null for none.
  final VoiceNotesViewModel? voice;

  const ReaderScrollView({
    required this.filePath,
    required this.onReady,
    required this.onPageChanged,
    required this.onFailed,
    required this.zoom,
    required this.onZoomChanged,
    required this.pageRequest,
    this.draw,
    this.selection,
    this.voice,
    super.key,
  });

  @override
  State<ReaderScrollView> createState() => _ReaderScrollViewState();
}

class _ReaderScrollViewState extends State<ReaderScrollView>
    with SingleTickerProviderStateMixin {
  static const _buttonScrollDuration = Duration(milliseconds: 250);

  final PdfViewerController _controller = PdfViewerController();

  /// Drives the ripples of a voice pin that is playing. It only runs while a
  /// note plays.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..addListener(_repaint);

  PdfDocument? _document;

  // True while a zoom the Reader asked for (the Zoom button, a double tap)
  // animates, so its in-between zooms are not mistaken for a pinch and sent
  // back.
  bool _zoomAnimating = false;

  /// The fingers on the viewer right now, by pointer id, on screen.
  final Map<int, Offset> _fingers = {};

  // The touch that may turn out to be a tap or a long press.
  Offset? _tapStart;
  Duration? _tapTime;
  bool _tapMoved = false;
  Timer? _longPressTimer;

  /// The page (starting at 0) a text selection began on, or null.
  final MutableState<int?> _selectingPage =
      MutableState<int?>(initialValue: null);

  /// The finger that is drawing a mark, and the page (starting at 0) the mark
  /// began on. While a mark is being drawn the finger belongs to it.
  final MutableState<int?> _strokePointer =
      MutableState<int?>(initialValue: null);
  int _strokePage = 0;

  bool get _drawMode => widget.draw?.isDrawing ?? false;

  /// The voice pin the current touch began on, or null. While it is set the
  /// touch belongs to the pin: a drag moves it and does not scroll.
  final MutableState<VoiceNoteEntity?> _pinTouch =
      MutableState<VoiceNoteEntity?>(initialValue: null);
  bool _pinMoving = false;

  /// Selecting text or moving a pin takes the finger, so the column does not
  /// scroll under it.
  bool get _ownsTouch =>
      _selectingPage.value != null ||
      _pinTouch.value != null ||
      _strokePointer.value != null;

  late final List<PdfViewerPagePaintCallback> _paintCallbacks = [_paintOnPage];

  /// What changes how the pages look: the marks, the selection and the pins.
  late final List<DataState<Object?>> _repaintOn = [
    widget.draw?.marks,
    widget.draw?.liveMark,
    widget.selection?.selection,
    widget.voice?.notes,
    widget.voice?.playback.currentId,
    widget.voice?.playback.isPlaying,
    widget.voice?.lifted,
  ].whereType<DataState<Object?>>().toList();

  @override
  void initState() {
    super.initState();
    widget.zoom.addListener(_onZoomRequested);
    widget.pageRequest.addListener(_onPageRequested);
    for (final source in _repaintOn) {
      source.addListener(_repaint);
    }
    widget.voice?.playback.isPlaying.addListener(_syncPulse);
    widget.draw?.mode.addListener(_onDrawModeChanged);
  }

  @override
  void dispose() {
    _longPressTimer?.cancel();
    widget.zoom.removeListener(_onZoomRequested);
    widget.pageRequest.removeListener(_onPageRequested);
    for (final source in _repaintOn) {
      source.removeListener(_repaint);
    }
    widget.voice?.playback.isPlaying.removeListener(_syncPulse);
    widget.draw?.mode.removeListener(_onDrawModeChanged);
    _pulse.dispose();
    _selectingPage.dispose();
    _pinTouch.dispose();
    _strokePointer.dispose();
    super.dispose();
  }

  /// Draw mode was switched on or off: a selection or a touch in progress is
  /// let go.
  void _onDrawModeChanged() {
    _longPressTimer?.cancel();
    widget.selection?.clear();
    if (mounted) {
      _selectingPage.value = null;
      _pinTouch.value = null;
      _strokePointer.value = null;
    }
  }

  /// Draws the pages again, to show a change in marks, selection or pins.
  void _repaint() {
    if (_controller.isReady) _controller.invalidate();
  }

  void _syncPulse() {
    final playing = widget.voice?.playback.isPlaying.value ?? false;
    final reduceMotion = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (playing && !reduceMotion) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else if (_pulse.isAnimating) {
      _pulse.stop();
    }
  }

  // ---------------------------------------------------------------- viewer

  /// The viewer's zoom as a percent of fitting the page to the screen width.
  int _currentPercent() {
    return (_controller.currentZoom / _controller.coverScale * 100).round();
  }

  void _onPageRequested() {
    final request = widget.pageRequest.value;
    if (request == null || !_controller.isReady) return;
    _controller.goToPage(
      pageNumber: request.page,
      anchor: PdfPageAnchor.top,
      duration: request.animated ? _buttonScrollDuration : Duration.zero,
    );
  }

  Future<void> _onZoomRequested() async {
    if (!_controller.isReady) return;
    final percent = widget.zoom.value;
    if (percent == _currentPercent()) return;
    await _zoomTo(percent, _controller.centerPosition);
  }

  /// Zooms to [percent] of fitting the page to the screen width, around
  /// [center] (a point in the document).
  Future<void> _zoomTo(int percent, Offset center) async {
    _zoomAnimating = true;
    try {
      await _controller.setZoom(
        center,
        _controller.coverScale * percent / 100,
      );
    } finally {
      _zoomAnimating = false;
    }
  }

  /// A double tap zooms in on the spot that was tapped, and a double tap on a
  /// zoomed page goes back to fitting the page, as in Swipe mode.
  bool _onGeneralTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (details.type != PdfViewerGeneralTapType.doubleTap) return false;
    // In draw mode a double tap is two dots, not a zoom.
    if (_drawMode || !controller.isReady) return true;
    final zoomedIn = _currentPercent() > PageZoom.turnPercent + 5;
    final target = zoomedIn
        ? PageZoom.turnPercent
        : (PageZoom.doubleTapScale * 100).round();
    unawaited(
      _zoomTo(target, details.documentPosition).then((_) {
        if (mounted) widget.onZoomChanged(target);
      }),
    );
    return true;
  }

  /// Tells the Reader about a pinch, so the Zoom button shows the real zoom.
  void _onViewChanged() {
    if (_zoomAnimating || !_controller.isReady) return;
    final percent = _currentPercent();
    if (percent != widget.zoom.value) widget.onZoomChanged(percent);
  }

  // -------------------------------------------------------------- painting

  /// Draws the marks, the text being selected and the voice pins of one page,
  /// on [pageRect] (the page, in the viewer's own coordinates).
  void _paintOnPage(Canvas canvas, Rect pageRect, PdfPage page) {
    final number = page.pageNumber;
    final marks = widget.draw?.marks.value;
    final live = widget.draw?.liveMark.value;
    if (marks != null &&
        (marks.any((mark) => mark.page == number) || live?.page == number)) {
      AnnotationPainter.paint(
        canvas,
        pageRect,
        page: number,
        marks: marks,
        live: live,
      );
    }
    final selected = widget.selection?.selection.value;
    if (selected != null && selected.page == number) {
      AnnotationPainter.paintSelection(canvas, pageRect, selected.points);
    }
    final voice = widget.voice;
    final notes = voice?.notes.value;
    if (voice != null && notes != null && notes.any((n) => n.page == number)) {
      AnnotationPainter.paintVoicePins(
        canvas,
        pageRect,
        page: number,
        notes: notes,
        activeId: voice.playback.currentId.value,
        pulse: _pulse.value,
        playing: voice.playback.isPlaying.value,
        liftedId: voice.lifted.value,
      );
    }
  }

  // ----------------------------------------------------------- coordinates

  /// The page (starting at 0) under [global], or null between pages.
  ///
  /// With [nearest], a point between pages (or beside one) gives the closest
  /// page instead of null, so a stroke started in a margin still lands.
  int? _pageAt(Offset global, {bool nearest = false}) {
    if (!_controller.isReady) return null;
    final doc = _controller.globalToDocument(global);
    if (doc == null) return null;
    final layouts = _controller.layout.pageLayouts;
    int? closest;
    var closestDistance = double.infinity;
    for (var i = 0; i < layouts.length; i++) {
      if (layouts[i].contains(doc)) return i;
      if (!nearest) continue;
      final gap = (layouts[i].center.dy - doc.dy).abs();
      if (gap < closestDistance) {
        closestDistance = gap;
        closest = i;
      }
    }
    return closest;
  }

  /// [global] as a position on page [index], from 0 to 1, even when the finger
  /// has moved off that page.
  InkPoint? _inkPointOn(int index, Offset global) {
    final doc = _controller.globalToDocument(global);
    if (doc == null) return null;
    final rect = _controller.layout.pageLayouts[index];
    return InkPoint(
      ((doc.dx - rect.left) / rect.width).clamp(0.0, 1.0).toDouble(),
      ((doc.dy - rect.top) / rect.height).clamp(0.0, 1.0).toDouble(),
    );
  }

  /// The voice pin under [global], if any.
  VoiceNoteEntity? _pinAt(Offset global) {
    final notes = widget.voice?.notes.value;
    if (notes == null || notes.isEmpty || !_controller.isReady) return null;
    final layouts = _controller.layout.pageLayouts;
    VoiceNoteEntity? nearest;
    var nearestDistance = double.infinity;
    for (final note in notes) {
      if (note.page < 1 || note.page > layouts.length) continue;
      final rect = layouts[note.page - 1];
      final onScreen = _controller.documentToGlobal(
        AnnotationPainter.pinCenter(rect, note),
      );
      if (onScreen == null) continue;
      // A pin grows with the page when zoomed, so its reach does too.
      final radius = AnnotationPainter.pinSize *
          (rect.width / AnnotationPainter.referenceWidth) /
          2 *
          _controller.currentZoom;
      final distance = (onScreen - global).distance;
      if (distance <= (radius > _pinReach ? radius : _pinReach) &&
          distance < nearestDistance) {
        nearestDistance = distance;
        nearest = note;
      }
    }
    return nearest;
  }

  // ---------------------------------------------------------------- touches

  void _onPointerDown(PointerDownEvent event) {
    _fingers[event.pointer] = event.position;
    if (_fingers.length > 1) {
      // A second finger makes it a pinch: never a tap, a selection, a pin or a
      // mark.
      _tapMoved = true;
      _longPressTimer?.cancel();
      _endPinTouch();
      _endSelectionTouch();
      _cancelStroke();
      return;
    }
    _tapStart = event.position;
    _tapTime = event.timeStamp;
    _tapMoved = false;
    _pinMoving = false;

    // One finger in draw mode draws.
    if (_drawMode) {
      _beginStroke(event);
      return;
    }

    final voice = widget.voice;
    final placing = voice?.placing.value != null;
    final pin = placing ? null : _pinAt(event.position);
    if (pin != null) {
      _pinTouch.value = pin;
      return;
    }

    // A new touch drops the last selection, and reads this page's text ahead
    // of a possible long press.
    final selection = widget.selection;
    if (selection == null || _document == null) return;
    selection.clear();
    final index = _pageAt(event.position);
    if (index != null) unawaited(selection.preload(_document!.pages[index]));
    if (!placing) {
      _longPressTimer =
          Timer(_longPress, () => _beginSelection(event.position));
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) return;
    _fingers[event.pointer] = event.position;
    final start = _tapStart;
    if (start != null && (event.position - start).distance > _tapSlop) {
      _tapMoved = true;
      // Moving before the long press is a scroll, not a selection.
      if (_selectingPage.value == null) _longPressTimer?.cancel();
    }
    if (_fingers.length != 1) return;
    if (_strokePointer.value == event.pointer) {
      final at = _inkPointOn(_strokePage, event.position);
      if (at != null) widget.draw?.moveMark(at);
      return;
    }
    final selecting = _selectingPage.value;
    if (selecting != null) {
      final at = _inkPointOn(selecting, event.position);
      if (at != null) widget.selection?.extend(at);
    }
    if (_pinTouch.value != null) _dragPin(event.position);
  }

  void _onPointerEnd(PointerEvent event) {
    final tapTime = _tapTime;
    if (event is PointerUpEvent &&
        _fingers.length == 1 &&
        _fingers.containsKey(event.pointer) &&
        !_tapMoved &&
        _selectingPage.value == null &&
        tapTime != null &&
        event.timeStamp - tapTime < _tapLimit) {
      _onTap(event.position);
    }
    _longPressTimer?.cancel();
    _endPinTouch();
    _endSelectionTouch();
    if (_strokePointer.value == event.pointer) {
      if (event is PointerCancelEvent) {
        _cancelStroke();
      } else {
        _finishStroke();
      }
    }
    _fingers.remove(event.pointer);
  }

  /// A finger went down in draw mode: starts a mark on the page it is over.
  void _beginStroke(PointerDownEvent event) {
    final draw = widget.draw;
    final index = _pageAt(event.position, nearest: true);
    final at = index == null ? null : _inkPointOn(index, event.position);
    if (draw == null || index == null || at == null) return;
    final fit = _controller.coverScale;
    _strokePage = index;
    _strokePointer.value = event.pointer;
    // The page's size in pixels, and the zoom, both measured from fitting the
    // page to the screen width (that is 100%).
    draw.beginMark(
      page: index + 1,
      at: at,
      pageSize: _controller.layout.pageLayouts[index].size * fit,
      scale: _controller.currentZoom / fit,
    );
  }

  void _finishStroke() {
    _strokePointer.value = null;
    widget.draw?.endMark();
  }

  /// A second finger came down, or the touch was cancelled: the mark that was
  /// being drawn is dropped.
  void _cancelStroke() {
    if (_strokePointer.value == null) return;
    _strokePointer.value = null;
    widget.draw?.cancelMark();
  }

  /// A long press: starts selecting text at the finger.
  void _beginSelection(Offset global) {
    final selection = widget.selection;
    final document = _document;
    if (selection == null || document == null) return;
    if (_fingers.length != 1 || _tapMoved || _pinTouch.value != null) return;
    final index = _pageAt(global);
    final at = index == null ? null : _inkPointOn(index, global);
    if (index == null || at == null) return;
    _selectingPage.value = index;
    unawaited(selection.begin(document.pages[index], at));
  }

  void _endSelectionTouch() {
    if (_selectingPage.value != null) _selectingPage.value = null;
  }

  /// A quick tap: places a new voice note's pin, or plays the note whose pin
  /// was tapped.
  void _onTap(Offset global) {
    final voice = widget.voice;
    if (voice == null) return;
    if (voice.placing.value != null) {
      final index = _pageAt(global);
      final at = index == null ? null : _pinPointOn(index, global);
      if (index == null || at == null) return;
      voice.placeAt(page: index + 1, x: at.x, y: at.y);
      return;
    }
    if (_drawMode) return;
    final note = _pinAt(global);
    if (note != null) unawaited(voice.onPinTapped(note));
  }

  /// [global] as a pin position on page [index], kept far enough from the
  /// page's edges that the whole pin stays on the page.
  InkPoint? _pinPointOn(int index, Offset global) {
    final doc = _controller.globalToDocument(global);
    if (doc == null) return null;
    final rect = _controller.layout.pageLayouts[index];
    final inset = AnnotationPainter.pinInset(rect);
    final room = rect.deflate(inset);
    if (room.isEmpty) return null;
    return InkPoint(
      (doc.dx.clamp(room.left, room.right) - rect.left) / rect.width,
      (doc.dy.clamp(room.top, room.bottom) - rect.top) / rect.height,
    );
  }

  /// The finger moved with a pin under it: once it has moved past a tap's
  /// slop the pin is picked up, then it follows.
  void _dragPin(Offset global) {
    final pin = _pinTouch.value;
    final voice = widget.voice;
    if (pin == null || voice == null) return;
    if (!_pinMoving) {
      if (!_tapMoved) return;
      if (!voice.beginMove(pin)) {
        // It cannot be moved yet (still saving): the touch is free again.
        _pinTouch.value = null;
        return;
      }
      _pinMoving = true;
      HapticFeedback.selectionClick();
    }
    final at = _pinPointOn(pin.page - 1, global);
    if (at != null) voice.moveTo(x: at.x, y: at.y);
  }

  /// The touch on a pin is over: a pin that was being dragged stays where it
  /// is and is saved.
  void _endPinTouch() {
    final moving = _pinMoving;
    _pinMoving = false;
    if (_pinTouch.value != null) _pinTouch.value = null;
    if (moving) {
      final voice = widget.voice;
      if (voice != null) unawaited(voice.endMove());
    }
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerEnd,
        onPointerCancel: _onPointerEnd,
        // Rebuilt when a touch starts or stops owning the finger, because the
        // viewer must not pan while it does.
        child: MultiStateBuilder(
          states: [_selectingPage, _pinTouch, _strokePointer],
          builder: (context, _, __) => _buildViewer(),
        ),
      ),
    );
  }

  Widget _buildViewer() {
    return PdfViewer.file(
      widget.filePath,
      controller: _controller,
      params: PdfViewerParams(
        backgroundColor: readerBackground,
        margin: 12,
        pageDropShadow: null,
        panEnabled: !_ownsTouch,
        // The Reader selects text itself (long press, then drag), so it can
        // mark it and ask about it; the viewer's own would clash.
        textSelectionParams: const PdfTextSelectionParams(enabled: false),
        pagePaintCallbacks: _paintCallbacks,
        onGeneralTap: _onGeneralTap,
        onViewerReady: (document, controller) {
          _document = document;
          controller.addListener(_onViewChanged);
          widget.onReady(document.pages.length);
        },
        onPageChanged: widget.onPageChanged,
        onDocumentLoadFinished: (documentRef, succeeded) {
          if (!succeeded) widget.onFailed();
        },
      ),
    );
  }
}
