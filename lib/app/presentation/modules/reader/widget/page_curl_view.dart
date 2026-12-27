import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_ink_geometry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/draw_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/page_curl_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/selection_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_notes_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/annotation_painter.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/page_curl_painter.dart';

part 'page_curl_touch.dart';
part 'page_curl_zoom.dart';

/// A tap is a quick touch that hardly moves.
const Duration _tapLimit = Duration(milliseconds: 400);
const double _tapSlop = 14;

/// How close a tap must be to a voice pin's centre to hit it, in pixels.
const double _pinReach = 24;

/// Swipe mode: one page on screen. Drag from the right to peel it off like a
/// paper page and turn to the next; drag from the left to bring the previous
/// one back. Let go and it finishes the turn, or falls back if it was only
/// lifted a little.
///
/// The page can be zoomed (from the Zoom button, by double tapping, or by
/// pinching). Pages turn only at exactly 100% zoom; at any other zoom a drag
/// just moves the page and nothing turns it. Touching with two fingers never
/// turns a page.
class PageCurlView extends StatefulWidget {
  final PdfDocument document;

  /// Called with the page number (starting at 1) when the page changes.
  final ValueChanged<int?> onPageChanged;

  /// The zoom the reader asked for, in percent (the Zoom button changes it).
  final DataState<int> zoom;

  /// Called with the zoom in percent when the page itself changes it: a
  /// double tap, or a reset when the page turns.
  final ValueChanged<int> onZoomChanged;

  /// The page the controls (previous, next, seekbar) asked for.
  final DataState<PageRequest?> pageRequest;

  /// Sideways drags turn pages from a side edge; up and down drags turn them
  /// from the bottom edge.
  final Axis axis;

  final DrawViewModel? draw;

  /// Text selection (long press and drag), or null for none.
  final SelectionViewModel? selection;

  /// Voice notes (their pins, and tapping a spot for a new one), or null.
  final VoiceNotesViewModel? voice;

  const PageCurlView({
    required this.document,
    required this.onPageChanged,
    required this.zoom,
    required this.onZoomChanged,
    required this.pageRequest,
    this.axis = Axis.horizontal,
    this.draw,
    this.selection,
    this.voice,
    super.key,
  });

  @override
  State<PageCurlView> createState() => _PageCurlViewState();
}

class _PageCurlViewState extends State<PageCurlView>
    with TickerProviderStateMixin {
  /// When true the white page card fills the whole area it is given, whatever
  /// the shape of the PDF page: the page is drawn whole inside it, with white
  /// space where its shape differs, and nothing is trimmed. When false the
  /// card itself shrinks to the shape of the first page.
  static const bool _fillArea = true;

  late final PageCurlViewModel _vm = PageCurlViewModel(
    document: widget.document,
    onPageChanged: widget.onPageChanged,
    onZoomChanged: widget.onZoomChanged,
    axis: widget.axis,
  );

  // Created in initState, not on first use: a controller first created in
  // dispose() (when the view is left before any turn or zoom) would look up
  // its ticker mode on an element that is already deactivated.
  late final AnimationController _settle;
  late final AnimationController _zoomAnimation;

  /// Drives the voice pins' pulse. It only runs while the page on screen has
  /// a pin, so a page without voice notes is not repainted for nothing.
  late final AnimationController _pinPulse;

  /// The fingers on the page right now, by pointer id, in page coordinates.
  final Map<int, Offset> _fingers = {};

  /// Where the page area starts inside this view.
  Offset _origin = Offset.zero;

  /// Where the last double tap landed, in page coordinates.
  Offset _doubleTapAt = Offset.zero;

  int? _strokePointer;

  // The touch that may turn out to be a tap: where and when it began, and
  // whether it moved or gained a second finger.
  Offset? _tapStart;
  Duration? _tapTime;
  bool _tapMoved = false;

  /// The pin the current touch began on, or null. While it is set the touch
  /// belongs to the pin: a drag moves the pin and does not turn the page.
  VoiceNoteEntity? _pinTouch;

  /// True once the finger has moved far enough to pick the pin up.
  bool _pinMoving = false;

  // The pinch that is going on, if any.
  bool _pinching = false;
  List<int> _pinchFingers = const [];
  PageZoom _pinchStart = PageZoom.fit;
  Offset _pinchStartFocal = Offset.zero;
  double _pinchStartDistance = 1;
  Offset _pinchFocal = Offset.zero;

  // The zoom animation that is running (or ran last).
  PageZoom _zoomFrom = PageZoom.fit;
  double _zoomTarget = 1;
  Offset _zoomFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _zoomAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(_onZoomTick);
    _pinPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    widget.zoom.addListener(_onZoomRequested);
    widget.pageRequest.addListener(_onPageRequested);
    widget.voice?.notes.addListener(_syncPinPulse);
    _vm.pageIndex.addListener(_syncPinPulse);
    _syncPinPulse();
  }

  /// Starts the pins' pulse while the page on screen has a voice note, and
  /// stops it otherwise. It stays still if the phone asks for less motion.
  void _syncPinPulse() {
    final voice = widget.voice;
    if (voice == null) return;
    final page = _vm.pageIndex.value + 1;
    final reduceMotion = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    final needed =
        !reduceMotion && voice.notes.value.any((note) => note.page == page);
    if (needed && !_pinPulse.isAnimating) {
      _pinPulse.repeat();
    } else if (!needed && _pinPulse.isAnimating) {
      _pinPulse.stop();
    }
  }

  @override
  void dispose() {
    widget.zoom.removeListener(_onZoomRequested);
    widget.pageRequest.removeListener(_onPageRequested);
    widget.voice?.notes.removeListener(_syncPinPulse);
    _vm.pageIndex.removeListener(_syncPinPulse);
    _pinPulse.dispose();
    _zoomAnimation.dispose();
    _settle.dispose();
    _vm.dispose();
    super.dispose();
  }

  /// Lets go of the page and animates it to where it belongs.
  Future<void> _release(DragEndDetails details) async {
    final velocity = details.velocity.pixelsPerSecond;
    final release = _vm.endDrag(
      widget.axis == Axis.horizontal ? velocity.dx : velocity.dy,
    );
    if (release != null) await _settleTo(release);
  }

  Future<void> _settleTo(CurlRelease release) async {
    void onTick() {
      final t = Curves.easeOutCubic.transform(_settle.value);
      _vm.moveTo(Offset.lerp(release.from, release.to, t)!);
    }

    _settle.value = 0;
    _settle.addListener(onTick);
    await _settle.forward();
    _settle.removeListener(onTick);
    if (!mounted) return;
    _vm.finishTurn();
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final first = widget.document.pages.first;
    final pageSize = Size(first.width, first.height);

    return LayoutBuilder(
      builder: (context, constraints) {
        final page = _fillArea
            ? constraints.biggest
            : applyBoxFit(
                BoxFit.contain,
                pageSize,
                constraints.biggest,
              ).destination;
        final origin = Offset(
          (constraints.maxWidth - page.width) / 2,
          (constraints.maxHeight - page.height) / 2,
        );
        _origin = origin;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _vm.configure(page, pixelRatio);
        });

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerEnd,
          onPointerCancel: _onPointerEnd,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTapDown: (d) => _doubleTapAt = d.localPosition - origin,
            onDoubleTap: () {
              if (!_ownsTouch) _onDoubleTap();
            },
            onPanStart: (d) {
              if (_ownsTouch) return;
              // A finger on the page takes over from a zoom in motion.
              _stopZoomAnimation();
              _vm.beginDrag(d.localPosition - origin);
            },
            onPanUpdate: (d) {
              if (_ownsTouch) return;
              _vm.updateDrag(d.localPosition - origin);
            },
            onPanEnd: (d) {
              if (_ownsTouch) return;
              _release(d);
            },
            onPanCancel: () {
              if (_ownsTouch) return;
              _release(DragEndDetails());
            },
            onLongPressStart: (d) {
              if (_ownsTouch) return;
              _beginSelection(d.localPosition - origin);
            },
            onLongPressMoveUpdate: (d) {
              if (_ownsTouch) return;
              _extendSelection(d.localPosition - origin);
            },
            child: Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: page,
                    painter: PageCurlPainter(
                      pageIndex: _vm.pageIndex,
                      images: _vm.images,
                      curl: _vm.curl,
                      view: _vm.view,
                      tile: _vm.tile,
                      annotations: widget.draw?.marks,
                      liveMark: widget.draw?.liveMark,
                      selection: widget.selection?.selection,
                      voiceNotes: widget.voice?.notes,
                      activeVoiceId: widget.voice?.playback.currentId,
                      voicePlaying: widget.voice?.playback.isPlaying,
                      liftedVoiceId: widget.voice?.lifted,
                      pinPulse: _pinPulse,
                      pageSizeOf: (index) {
                        final page = widget.document.pages[index];
                        return Size(page.width, page.height);
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
