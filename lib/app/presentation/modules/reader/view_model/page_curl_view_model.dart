import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Axis;
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_curl_geometry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';

/// Where a released page goes, and whether the turn counts.
class CurlRelease {
  final Offset from;
  final Offset to;
  final bool completes;

  const CurlRelease({
    required this.from,
    required this.to,
    required this.completes,
  });
}

/// The state behind the page-turning view: the page being read, the page
/// pictures, the page being turned right now, and the zoom.
class PageCurlViewModel extends ViewModel {
  /// How far a page must be turned (0 to 1) to carry on by itself.
  static const double _completeAt = 0.3;

  /// How fast a flick (pixels per second) turns the page whatever the distance.
  static const double _flickSpeed = 700;

  /// How many pages on each side of the current one are kept ready.
  static const int _keepAround = 2;

  /// How long the zoom must be still before the sharp picture is drawn.
  static const Duration _tileDelay = Duration(milliseconds: 140);

  final PdfDocument document;
  final ValueChanged<int?> onPageChanged;

  /// Called with the zoom in percent when the view resets it by itself.
  final ValueChanged<int> onZoomChanged;

  /// The direction pages are dragged: sideways ([Axis.horizontal]) peels the
  /// page off a side edge, up and down ([Axis.vertical]) peels it off the
  /// bottom edge.
  final Axis axis;

  PageCurlViewModel({
    required this.document,
    required this.onPageChanged,
    required this.onZoomChanged,
    this.axis = Axis.horizontal,
  });

  bool get _horizontal => axis == Axis.horizontal;

  /// The page being read (0-based).
  late final MutableState<int> pageIndex = createMutableState<int>(
    initialValue: 0,
  );

  /// The drawn pictures of nearby pages, by page index.
  late final MutableState<Map<int, ui.Image>> images =
      createMutableState<Map<int, ui.Image>>(initialValue: const {});

  /// The page being turned, or null when the page is at rest.
  late final MutableState<CurlState?> curl = createMutableState<CurlState?>(
    initialValue: null,
  );

  /// How far the page is zoomed in and which part shows.
  late final MutableState<PageZoom> view = createMutableState<PageZoom>(
    initialValue: PageZoom.fit,
  );

  /// A sharp picture of what is on screen while zoomed in, null while the
  /// zoom is still changing.
  late final MutableState<ZoomTile?> tile = createMutableState<ZoomTile?>(
    initialValue: null,
  );

  Size _size = Size.zero;
  double _pixelRatio = 1;
  int _generation = 0;
  bool _disposed = false;
  final Set<int> _loading = {};

  Offset? _dragStart;
  bool _completes = false;

  // Where the page was when a zoomed-in drag began.
  Offset _panOrigin = Offset.zero;

  /// Set while two or more fingers are down, until they are all lifted. Such
  /// a touch is never a page turn.
  bool _ignoreTouch = false;

  Timer? _tileTimer;
  int _tileGeneration = 0;

  int get pageCount => document.pages.length;

  /// The size of the page area.
  Size get area => _size;

  /// True while a page is being turned, a finger is dragging the page, or a
  /// multi-finger touch is going on, so a new zoom must wait.
  bool get isBusy => curl.value != null || _ignoreTouch || _dragStart != null;

  /// Tells the view model how big a page is on screen. Pictures are drawn
  /// again when the size changes.
  void configure(Size size, double pixelRatio) {
    if (size == _size && pixelRatio == _pixelRatio) return;
    _size = size;
    _pixelRatio = pixelRatio;
    _generation++;
    _loading.clear();
    final old = images.value.values.toList();
    images.value = const {};
    for (final image in old) {
      image.dispose();
    }
    _resetZoom();
    _ensureImages();
  }

  Future<void> _ensureImages() async {
    if (_size.isEmpty) return;
    final center = pageIndex.value;
    for (final index in [
      center,
      center + 1,
      center - 1,
      center + 2,
      center - 2,
    ]) {
      if (index < 0 || index >= pageCount) continue;
      if (images.value.containsKey(index) || !_loading.add(index)) continue;
      unawaited(_load(index));
    }
    _evictFarPages(center);
  }

  Future<void> _load(int index) async {
    final generation = _generation;
    try {
      // Draw the whole page as large as fits inside the area; the painter
      // centres it on the white card.
      final page = document.pages[index];
      final aspect = page.height / page.width;
      final fitWidth = math.min(_size.width, _size.height / aspect);
      final rendered = await page.render(
        fullWidth: fitWidth * _pixelRatio,
        fullHeight: fitWidth * aspect * _pixelRatio,
      );
      if (rendered == null) return;
      final image = await rendered.createImage();
      rendered.dispose();
      if (_disposed || generation != _generation) {
        image.dispose();
        return;
      }
      images.value = {...images.value, index: image};
    } catch (error) {
      debugPrint('[Reader] could not draw page ${index + 1}: $error');
    } finally {
      if (generation == _generation) _loading.remove(index);
    }
  }

  void _evictFarPages(int center) {
    final far = images.value.keys
        .where((index) => (index - center).abs() > _keepAround)
        .toList();
    if (far.isEmpty) return;
    final kept = {...images.value};
    for (final index in far) {
      kept.remove(index)?.dispose();
    }
    images.value = kept;
  }

  // ---------------------------------------------------------------- zoom

  /// Shows the page at [zoom]. The sharp picture of the zoomed page is drawn
  /// once the zoom has stopped changing.
  void setView(PageZoom zoom) {
    view.value = zoom;
    _tileTimer?.cancel();
    if (!zoom.isZoomed) {
      _clearTile();
      return;
    }
    _tileTimer = Timer(_tileDelay, _renderTile);
  }

  /// Back to the whole page at 100%, and tells the owner of the zoom.
  void _resetZoom() {
    setView(PageZoom.fit);
    onZoomChanged(100);
  }

  void _clearTile() {
    _tileGeneration++;
    final old = tile.value;
    tile.value = null;
    old?.image.dispose();
  }

  /// Draws the part of the page that is on screen at the current zoom, at the
  /// sharpness the zoom needs (rather than stretching the 100% picture).
  Future<void> _renderTile() async {
    final zoom = view.value;
    if (!zoom.isZoomed || _size.isEmpty || curl.value != null) return;
    final index = pageIndex.value;
    final generation = ++_tileGeneration;
    try {
      final page = document.pages[index];
      final aspect = page.height / page.width;
      // Where the whole page sits in the area at 100%: as large as fits,
      // centred, with white card around it where the shapes differ.
      final fitWidth = math.min(_size.width, _size.height / aspect);
      final fitHeight = fitWidth * aspect;
      final fitX = (_size.width - fitWidth) / 2;
      final fitY = (_size.height - fitHeight) / 2;
      final scale = zoom.scale;
      final ratio = _pixelRatio;

      // The page's edges on the screen at this zoom, and the part of it that
      // is on screen (the zoomed area can reach past the page into the white).
      final pageLeft = zoom.offset.dx + scale * fitX;
      final pageTop = zoom.offset.dy + scale * fitY;
      final pageWidth = scale * fitWidth;
      final pageHeight = scale * fitHeight;
      final visibleLeft = math.max(0.0, pageLeft);
      final visibleTop = math.max(0.0, pageTop);
      final visibleRight = math.min(_size.width, pageLeft + pageWidth);
      final visibleBottom = math.min(_size.height, pageTop + pageHeight);
      if (visibleRight <= visibleLeft || visibleBottom <= visibleTop) return;

      final fullWidth = pageWidth * ratio;
      final fullHeight = pageHeight * ratio;
      final x = ((visibleLeft - pageLeft) * ratio).round();
      final y = ((visibleTop - pageTop) * ratio).round();
      final width = math.max(
        1,
        math.min(
          ((visibleRight - visibleLeft) * ratio).round(),
          fullWidth.round() - x,
        ),
      );
      final height = math.max(
        1,
        math.min(
          ((visibleBottom - visibleTop) * ratio).round(),
          fullHeight.round() - y,
        ),
      );

      final rendered = await page.render(
        x: x,
        y: y,
        width: width,
        height: height,
        fullWidth: fullWidth,
        fullHeight: fullHeight,
      );
      if (rendered == null) return;
      final part = await rendered.createImage();
      rendered.dispose();

      // Put that part where it belongs on a white sheet as big as the screen,
      // so the tile covers the whole area like the 100% picture does.
      final sheetWidth = (_size.width * ratio).round();
      final sheetHeight = (_size.height * ratio).round();
      final recorder = ui.PictureRecorder();
      final sheet = ui.Canvas(recorder);
      sheet.drawRect(
        ui.Rect.fromLTWH(0, 0, sheetWidth.toDouble(), sheetHeight.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      sheet.drawImage(
        part,
        Offset(
          (visibleLeft * ratio).round().toDouble(),
          (visibleTop * ratio).round().toDouble(),
        ),
        ui.Paint(),
      );
      part.dispose();
      final picture = recorder.endRecording();
      final image = await picture.toImage(sheetWidth, sheetHeight);
      picture.dispose();
      if (_disposed ||
          generation != _tileGeneration ||
          view.value != zoom ||
          pageIndex.value != index) {
        image.dispose();
        return;
      }
      final old = tile.value;
      tile.value = ZoomTile(pageIndex: index, view: zoom, image: image);
      old?.image.dispose();
    } catch (error) {
      debugPrint('[Reader] could not draw the zoomed page: $error');
    }
  }

  // ------------------------------------------------------------- touches

  /// A finger went down at [position] (in page coordinates).
  void beginDrag(Offset position) {
    if (curl.value != null || _ignoreTouch) return;
    _dragStart = position;

    _panOrigin = view.value.offset;
  }

  /// The finger moved to [position].
  void updateDrag(Offset position) {
    final start = _dragStart;
    if (start == null || _size.isEmpty || _ignoreTouch) return;
    final delta = position - start;

    var state = curl.value;
    if (state == null) {
      // Past the zoom limit for turning pages (see PageZoom.allowsPageTurn),
      // a drag only moves the page. No page turn can start at all.
      if (!view.value.allowsPageTurn) {
        _panZoomed(delta);
        return;
      }
      final along = _horizontal ? delta.dx : delta.dy;
      if (along.abs() < 8) return;
      // Dragging left (or up) turns to the next page.
      final forward = along < 0;
      final index = pageIndex.value;
      if (forward ? index >= pageCount - 1 : index <= 0) return;
      // The page peels from the corner nearest to where the finger started.
      final corner = _horizontal
          ? Offset(
              _size.width,
              start.dy > _size.height / 2 ? _size.height : 0.0,
            )
          : Offset(
              start.dx > _size.width / 2 ? _size.width : 0.0,
              _size.height,
            );
      state = CurlState(
        topIndex: forward ? index : index - 1,
        underIndex: forward ? index + 1 : index,
        forward: forward,
        corner: corner,
        point: corner,
      );
      // A page is always turned from the whole page at 100%.
      if (view.value.isZoomed) _resetZoom();
    }
    curl.value = state.withPoint(_heldPoint(state, delta));
  }

  /// Moves the zoomed page by [delta] from where it was when the drag began.
  void _panZoomed(Offset delta) {
    setView(view.value.movedTo(_panOrigin + delta, _size));
  }

  /// A second finger touched down. The touch is not a page turn, so a turn
  /// that had already begun is let go and the rest of the touch is ignored.
  /// Returns where that page should settle, or null.
  CurlRelease? cancelForMultiTouch() {
    final release = curl.value == null ? null : endDrag(0, cancel: true);
    _ignoreTouch = true;
    _dragStart = null;
    return release;
  }

  /// Ignores the rest of this touch (two or more fingers are down) without
  /// touching a page that is already settling.
  void ignoreTouch() {
    _ignoreTouch = true;
    _dragStart = null;
  }

  /// Every finger is up: touches count again.
  void touchesEnded() => _ignoreTouch = false;

  /// Where the page corner is held for a finger that has moved by [delta].
  Offset _heldPoint(CurlState state, Offset delta) {
    final w = _size.width;
    final h = _size.height;
    if (_horizontal) {
      final x = state.forward ? w + delta.dx : -w + 2 * delta.dx;
      final y = state.corner.dy + delta.dy * 0.8;
      return Offset(
        x.clamp(-w, w).toDouble(),
        y.clamp(0.0, h).toDouble(),
      );
    }
    final y = state.forward ? h + delta.dy : -h + 2 * delta.dy;
    final x = state.corner.dx + delta.dx * 0.8;
    return Offset(
      x.clamp(0.0, w).toDouble(),
      y.clamp(-h, h).toDouble(),
    );
  }

  /// The finger lifted at [velocity], in pixels per second along the drag
  /// direction. Returns where the page should settle, or null when no page was
  /// being turned. With [cancel] the page always falls back.
  CurlRelease? endDrag(double velocity, {bool cancel = false}) {
    _dragStart = null;
    if (_ignoreTouch) return null;
    final state = curl.value;
    if (state == null) return null;
    final w = _size.width;
    final h = _size.height;
    final length = _horizontal ? w : h;
    final held = _horizontal ? state.point.dx : state.point.dy;
    final progress = state.forward
        ? (length - held) / (2 * length)
        : (held + length) / (2 * length);
    final flicked =
        state.forward ? velocity < -_flickSpeed : velocity > _flickSpeed;
    final flickedBack =
        state.forward ? velocity > _flickSpeed : velocity < -_flickSpeed;
    _completes =
        !cancel && (flicked || (!flickedBack && progress > _completeAt));

    final away =
        _horizontal ? Offset(-w, state.corner.dy) : Offset(state.corner.dx, -h);
    final target = (state.forward == _completes) ? away : state.corner;
    return CurlRelease(from: state.point, to: target, completes: _completes);
  }

  /// Starts turning to the next (or previous) page without a finger, for the
  /// Previous and Next buttons. Returns how the page should settle, like
  /// [endDrag], or null when no page can turn now (a turn or touch is going on,
  /// or this is the first or last page).
  CurlRelease? startAutoTurn({required bool forward}) {
    if (_size.isEmpty || isBusy) return null;
    final index = pageIndex.value;
    if (forward ? index >= pageCount - 1 : index <= 0) return null;
    // A page is always turned from the whole page at 100%.
    if (view.value.isZoomed) _resetZoom();

    final corner = Offset(_size.width, _size.height);
    final away = _horizontal
        ? Offset(-_size.width, _size.height)
        : Offset(_size.width, -_size.height);
    // A page turned forward leaves from its corner; one brought back starts
    // off the screen. This is where a finger drag would put them.
    final from = forward ? corner : away;
    curl.value = CurlState(
      topIndex: forward ? index : index - 1,
      underIndex: forward ? index + 1 : index,
      forward: forward,
      corner: corner,
      point: from,
    );
    _completes = true;
    return CurlRelease(
      from: from,
      to: forward ? away : corner,
      completes: true,
    );
  }

  /// Shows [index] (0-based) straight away, with no page turn. Used by the
  /// seekbar. Does nothing while a turn or touch is going on.
  void jumpToPage(int index) {
    if (index < 0 || index >= pageCount || index == pageIndex.value) return;
    if (isBusy) {
      debugPrint('[Reader] jump to ${index + 1} dropped: page view is busy');
      return;
    }
    debugPrint('[Reader] jump ${pageIndex.value + 1} -> ${index + 1}');
    pageIndex.value = index;
    // Another page always starts at 100%.
    _resetZoom();
    onPageChanged(index + 1);
    _ensureImages();
  }

  /// Moves the held corner while a released page settles.
  void moveTo(Offset point) {
    final state = curl.value;
    if (state != null) curl.value = state.withPoint(point);
  }

  /// The page has settled: show the page it ended on, at 100%.
  void finishTurn() {
    final state = curl.value;
    if (state == null) return;
    var index = pageIndex.value;
    if (_completes) index += state.forward ? 1 : -1;
    _completes = false;
    final changed = index != pageIndex.value;
    pageIndex.value = index;
    curl.value = null;
    // Turning to another page always starts it at 100%.
    _resetZoom();
    if (changed) onPageChanged(index + 1);
    _ensureImages();
  }

  @override
  void dispose() {
    _disposed = true;
    _tileTimer?.cancel();
    tile.value?.image.dispose();
    for (final image in images.value.values) {
      image.dispose();
    }
    super.dispose();
  }
}
