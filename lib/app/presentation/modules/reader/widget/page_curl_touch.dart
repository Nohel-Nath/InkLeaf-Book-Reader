part of 'page_curl_view.dart';

/// Touches on [PageCurlView]: taps, voice pins, drawing, selecting, pointers.
extension _PageCurlTouch on _PageCurlViewState {
  bool get _drawMode => widget.draw?.isDrawing ?? false;

  /// The reader is choosing where a new voice note's pin goes.
  bool get _placing => widget.voice?.placing.value != null;

  /// Drawing and placing a pin both own the finger: no page turn, no
  /// double-tap zoom, no text selection. Two fingers still zoom and move.
  bool get _ownsTouch => _drawMode || _placing || _pinTouch != null;

  /// A quick tap at [position]: puts a new voice note's pin there, or opens
  /// the voice note whose pin was tapped.
  void _onTap(Offset position) {
    final voice = widget.voice;
    if (voice == null || _vm.area.isEmpty || _vm.curl.value != null) return;
    if (voice.placing.value != null) {
      final at = _areaPointAt(position);
      if (at == null) return;
      voice.placeAt(page: _vm.pageIndex.value + 1, x: at.x, y: at.y);
      return;
    }
    if (_drawMode) return;
    final note = _pinAt(position, voice.notes.value);
    if (note != null) unawaited(voice.onPinTapped(note));
  }

  /// The voice pin under [position] on the page being read, if any.
  VoiceNoteEntity? _pinAt(Offset position, List<VoiceNoteEntity> notes) {
    final zoom = _vm.view.value;
    final rect = _pageRect();
    final area = Offset.zero & _vm.area;
    final page = _vm.pageIndex.value + 1;
    VoiceNoteEntity? nearest;
    var nearestDistance = double.infinity;
    for (final note in notes) {
      if (note.page != page) continue;
      final onScreen = AnnotationPainter.pinCenter(
        rect,
        note,
        bounds: area,
        zoom: zoom,
      );
      final distance = (onScreen - position).distance;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = note;
      }
    }
    return nearestDistance <= _pinReach ? nearest : null;
  }

  /// Where the whole PDF page sits inside the area at 100% zoom.
  Rect _pageRect() {
    final page = widget.document.pages[_vm.pageIndex.value];
    return PageInkGeometry.pageRect(_vm.area, page.width, page.height);
  }

  /// [position] (a point in the area, on screen) as a position on the page,
  /// from 0 to 1, whatever the zoom.
  InkPoint? _inkPointAt(Offset position) {
    if (_vm.area.isEmpty) return null;
    final zoom = _vm.view.value;
    final rect = _pageRect();
    final q = (position - zoom.offset) / zoom.scale;
    return InkPoint(
      ((q.dx - rect.left) / rect.width).clamp(0.0, 1.0).toDouble(),
      ((q.dy - rect.top) / rect.height).clamp(0.0, 1.0).toDouble(),
    );
  }

  void _beginStroke(int pointer) {
    final draw = widget.draw;
    final at = _inkPointAt(_fingers[pointer]!);
    if (draw == null || at == null) return;
    _stopZoomAnimation();
    _strokePointer = pointer;
    draw.beginMark(
      page: _vm.pageIndex.value + 1,
      at: at,
      pageSize: _pageRect().size,
      scale: _vm.view.value.scale,
    );
  }

  void _extendStroke(Offset position) {
    final at = _inkPointAt(position);
    if (at != null) widget.draw?.moveMark(at);
  }

  void _finishStroke() {
    _strokePointer = null;
    widget.draw?.endMark();
  }

  /// A second finger came down, or the touch was cancelled: the mark that was
  /// being drawn is dropped.
  void _cancelStroke() {
    if (_strokePointer == null) return;
    _strokePointer = null;
    widget.draw?.cancelMark();
  }

  /// [position] (a point in the area, on screen) as a position measured on the
  /// PDF page, but not limited to the page: it can lie in the space around it,
  /// anywhere in the Reader area. Used for voice pins.
  ///
  /// The point is first kept inside the area on screen, far enough from every
  /// edge that the pin (its radius plus a 2dp gap) stays fully inside, at any
  /// zoom. That is the same rule the painter applies, so the pin is drawn
  /// exactly where the finger put it.
  InkPoint? _areaPointAt(Offset position) {
    if (_vm.area.isEmpty) return null;
    final zoom = _vm.view.value;
    final rect = _pageRect();
    final room = (Offset.zero & _vm.area).deflate(
      AnnotationPainter.pinInset(rect),
    );
    if (room.isEmpty) return null;
    final onScreen = Offset(
      position.dx.clamp(room.left, room.right).toDouble(),
      position.dy.clamp(room.top, room.bottom).toDouble(),
    );
    // Back to the page at 100% zoom, then to a position on the page.
    final q = (onScreen - zoom.offset) / zoom.scale;
    return InkPoint(
      (q.dx - rect.left) / rect.width,
      (q.dy - rect.top) / rect.height,
    );
  }

  /// The pin follows the finger anywhere in the Reader area.
  void _movePin(Offset position) {
    final at = _areaPointAt(position);
    if (at != null) widget.voice?.moveTo(x: at.x, y: at.y);
  }

  /// The finger moved with a pin under it: once it has moved past a tap's
  /// slop the pin is picked up, then it follows.
  void _dragPin(Offset position) {
    final pin = _pinTouch;
    final voice = widget.voice;
    if (pin == null || voice == null || _fingers.length != 1) return;
    if (_pinMoving) {
      _movePin(position);
    } else if (_tapMoved) {
      if (voice.beginMove(pin)) {
        _pinMoving = true;
        HapticFeedback.selectionClick();
        _movePin(position);
      } else {
        // It cannot be moved yet (still saving): the touch is free again.
        _pinTouch = null;
      }
    }
  }

  /// The touch on a pin is over (finger lifted, cancelled, or a second finger
  /// arrived): a pin that was being dragged stays where it is and is saved.
  void _endPinTouch() {
    final moving = _pinMoving;
    _pinTouch = null;
    _pinMoving = false;
    if (moving) {
      final voice = widget.voice;
      if (voice != null) unawaited(voice.endMove());
    }
  }

  /// A long press: starts selecting text at the finger.
  void _beginSelection(Offset position) {
    final selection = widget.selection;
    final at = _inkPointAt(position);
    if (selection == null || at == null || _vm.curl.value != null) return;
    unawaited(
      selection.begin(widget.document.pages[_vm.pageIndex.value], at),
    );
  }

  /// The finger moved after a long press: stretches the selection.
  void _extendSelection(Offset position) {
    final at = _inkPointAt(position);
    if (at != null) widget.selection?.extend(at);
  }

  void _onPointerDown(PointerDownEvent event) {
    _fingers[event.pointer] = event.localPosition - _origin;
    if (_fingers.length == 1) {
      _tapStart = event.localPosition - _origin;
      _tapTime = event.timeStamp;
      _tapMoved = false;
      // A touch that begins on a voice pin belongs to the pin.
      _pinTouch = null;
      _pinMoving = false;
      final voice = widget.voice;
      if (voice != null &&
          !_drawMode &&
          !_placing &&
          !_vm.area.isEmpty &&
          _vm.curl.value == null) {
        _pinTouch = _pinAt(event.localPosition - _origin, voice.notes.value);
      }
    } else {
      // A second finger makes it a pinch, never a tap, and lets go of a pin.
      _tapMoved = true;
      _endPinTouch();
    }
    // A new touch drops the last selection, and reads this page's text ahead
    // of a possible long press.
    final selection = widget.selection;
    if (selection != null && _fingers.length == 1 && !_drawMode) {
      selection.clear();
      if (!_vm.area.isEmpty) {
        unawaited(
          selection.preload(widget.document.pages[_vm.pageIndex.value]),
        );
      }
    }
    // One finger in draw mode draws.
    if (_fingers.length == 1 && _drawMode && !_vm.isBusy) {
      _beginStroke(event.pointer);
    }
    if (_fingers.length < 2) return;

    // Two fingers: a pinch, never a page turn and never a mark. A turn that
    // had begun is let go (unless it is already settling), and the rest of
    // the touch is ignored by the page-turn code.
    _cancelStroke();
    _stopZoomAnimation();
    if (_settle.isAnimating) {
      _vm.ignoreTouch();
    } else {
      final release = _vm.cancelForMultiTouch();
      if (release != null) _settleTo(release);
    }
    if (_fingers.length == 2) _beginPinch();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) return;
    _fingers[event.pointer] = event.localPosition - _origin;
    final tapStart = _tapStart;
    if (tapStart != null &&
        (_fingers[event.pointer]! - tapStart).distance > _tapSlop) {
      _tapMoved = true;
    }
    _dragPin(_fingers[event.pointer]!);
    if (_strokePointer == event.pointer) {
      _extendStroke(_fingers[event.pointer]!);
    }
    if (_pinching) _updatePinch();
  }

  void _onPointerEnd(PointerEvent event) {
    // A quick touch that hardly moved is a tap.
    final tapTime = _tapTime;
    if (event is PointerUpEvent &&
        _fingers.length == 1 &&
        _fingers.containsKey(event.pointer) &&
        !_tapMoved &&
        !_pinching &&
        tapTime != null &&
        event.timeStamp - tapTime < _tapLimit) {
      _onTap(_fingers[event.pointer]!);
    }
    _endPinTouch();
    if (_strokePointer == event.pointer) {
      if (event is PointerCancelEvent) {
        _cancelStroke();
      } else {
        _finishStroke();
      }
    }
    _fingers.remove(event.pointer);
    if (_pinching && _pinchFingers.contains(event.pointer)) _endPinch();
    if (_fingers.isEmpty) _vm.touchesEnded();
  }
}
