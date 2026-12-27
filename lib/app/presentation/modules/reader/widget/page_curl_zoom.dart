part of 'page_curl_view.dart';

/// Zooming, double tap, pinching and page requests for [PageCurlView].
extension _PageCurlZoom on _PageCurlViewState {
  /// Zooms to [target] (1 is 100%), keeping the point under [focal] still.
  void _zoomTo(double target, Offset focal) {
    final from = _vm.view.value;
    _zoomTarget = target;
    if ((from.scale - target).abs() < 0.001) return;
    _zoomFrom = from;
    _zoomFocal = focal;
    _zoomAnimation.forward(from: 0);
  }

  /// Stops a zoom that is in motion where it is, and shows the zoom it
  /// reached (so the label and the page agree, and the zoom limit for turning
  /// pages is judged on what is really on screen).
  void _stopZoomAnimation() {
    final wasMoving = _zoomAnimation.isAnimating;
    _zoomAnimation.stop();
    final scale = _vm.view.value.scale;
    _zoomTarget = scale;
    if (wasMoving) widget.onZoomChanged((scale * 100).round());
  }

  void _onZoomTick() {
    final t = Curves.easeOutCubic.transform(_zoomAnimation.value);
    final scale = _zoomFrom.scale + (_zoomTarget - _zoomFrom.scale) * t;
    _vm.setView(_zoomFrom.zoomedAbout(scale, _zoomFocal, _vm.area));
  }

  /// The Zoom button (or a reset) changed the zoom: zoom about the middle of
  /// the page.
  void _onZoomRequested() {
    final target = widget.zoom.value / 100;
    // The zoom is shown in whole percent, so allow for the rounding.
    if ((target - _zoomTarget).abs() < 0.006) return;
    if (_vm.isBusy) {
      // A touch is in progress: the request waits, and the label goes back to
      // the zoom the page really has.
      widget.onZoomChanged((_vm.view.value.scale * 100).round());
      return;
    }
    final area = _vm.area;
    _zoomTo(target, Offset(area.width / 2, area.height / 2));
  }

  /// The Previous or Next button or the seekbar asked for another page. The
  /// buttons turn the page with the usual page-turn animation; the seekbar
  /// goes straight to the page. A request that comes while a turn or a touch
  /// is going on is dropped, and the controls fall back to the real page.
  void _onPageRequested() {
    final request = widget.pageRequest.value;
    if (request == null) return;
    final target = request.page - 1;
    final current = _vm.pageIndex.value;
    debugPrint('[Reader] page view got request: page ${request.page} '
        '(showing ${current + 1}, animated: ${request.animated})');
    if (target < 0 || target >= _vm.pageCount || target == current) return;
    if (_settle.isAnimating || _pinching) {
      debugPrint('[Reader] request dropped: turning or pinching');
      return;
    }
    _stopZoomAnimation();

    if (request.animated && (target - current).abs() == 1) {
      final release = _vm.startAutoTurn(forward: target > current);
      if (release != null) _settleTo(release);
    } else {
      _vm.jumpToPage(target);
    }
  }

  /// Double tap: zoom in to 200% around the tapped point, or back out to 100%.
  void _onDoubleTap() {
    if (_vm.isBusy || _vm.area.isEmpty) return;
    final target = _vm.view.value.isZoomed ? 1.0 : PageZoom.doubleTapScale;
    _zoomTo(target, _doubleTapAt);
    widget.onZoomChanged((target * 100).round());
  }

  void _beginPinch() {
    // A page that is still settling after a turn is left alone.
    if (_vm.curl.value != null || _vm.area.isEmpty) return;
    final ids = _fingers.keys.toList();
    final a = _fingers[ids[0]]!;
    final b = _fingers[ids[1]]!;
    final distance = (a - b).distance;
    if (distance < 1) return;
    _pinching = true;
    _pinchFingers = ids;
    _pinchStart = _vm.view.value;
    _pinchStartFocal = (a + b) / 2;
    _pinchFocal = _pinchStartFocal;
    _pinchStartDistance = distance;
  }

  /// Zooms by how much the two fingers have moved apart or together, keeping
  /// the point they started on under their midpoint.
  void _updatePinch() {
    final a = _fingers[_pinchFingers[0]];
    final b = _fingers[_pinchFingers[1]];
    if (a == null || b == null) return;
    _pinchFocal = (a + b) / 2;
    final zoom = PageZoom.pinched(
      start: _pinchStart,
      startFocal: _pinchStartFocal,
      factor: (a - b).distance / _pinchStartDistance,
      focal: _pinchFocal,
      size: _vm.area,
    );
    _zoomTarget = zoom.scale;
    _vm.setView(zoom);
    widget.onZoomChanged((zoom.scale * 100).round());
  }

  /// The pinch is over. A zoom that is barely above 100% goes back to 100%.
  void _endPinch() {
    _pinching = false;
    final zoom = _vm.view.value;
    _zoomTarget = zoom.scale;
    if (zoom.scale < PageZoom.snapBelow) {
      _zoomTo(1, _pinchFocal);
      widget.onZoomChanged(100);
    }
  }
}
