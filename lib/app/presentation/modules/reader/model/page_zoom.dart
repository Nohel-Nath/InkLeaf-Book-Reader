import 'dart:ui';

/// How far the page is zoomed in, and which part of it is showing.
///
/// A point at `q` on the page (in screen pixels at 100%) is drawn at
/// `offset + scale * q`. The offset is never allowed to pull the page's edge
/// away from the edge of the screen, so the page always fills the screen.
class PageZoom {
  /// The smallest and largest zoom, as a factor (1 is 100%).
  static const double minScale = 1;
  static const double maxScale = 4;

  /// The zoom steps of the Zoom button, in percent.
  static const List<int> steps = [100, 120, 140, 160, 180, 200];

  /// The zoom a double tap zooms in to.
  static const double doubleTapScale = 2;

  /// A pinch that ends below this zoom (110%) goes back to 100%.
  static const double snapBelow = 1.1;

  /// The only zoom, in percent, at which a page can be turned. At any other
  /// zoom no gesture turns a page.
  static const int turnPercent = 100;

  /// The step after [percent]: 100, 120, 140, 160, 180, 200, then 100 again. Any
  /// other value (for example after a double tap) goes to the next step up.
  static int nextStep(int percent) {
    for (final step in steps) {
      if (step > percent) return step;
    }
    return steps.first;
  }

  final double scale;
  final Offset offset;

  const PageZoom(this.scale, this.offset);

  /// The whole page, not zoomed.
  static const PageZoom fit = PageZoom(1, Offset.zero);

  bool get isZoomed => scale > 1.001;

  /// True only at 100% (as the zoom is shown in percent), the only zoom at
  /// which a page can be turned.
  bool get allowsPageTurn => (scale * 100).round() == turnPercent;

  /// [offset] moved so the zoomed page still covers a screen of [size].
  static Offset clampOffset(Offset offset, double scale, Size size) {
    return Offset(
      offset.dx.clamp(size.width * (1 - scale), 0.0).toDouble(),
      offset.dy.clamp(size.height * (1 - scale), 0.0).toDouble(),
    );
  }

  /// The same zoom with the page moved to [offset] (kept on screen).
  PageZoom movedTo(Offset offset, Size size) {
    return PageZoom(scale, clampOffset(offset, scale, size));
  }

  /// Zoomed to [newScale] so that the point under [focal] stays where it is.
  PageZoom zoomedAbout(double newScale, Offset focal, Size size) {
    final next = newScale.clamp(minScale, maxScale).toDouble();
    final ratio = next / scale;
    final raw = focal - (focal - offset) * ratio;
    return PageZoom(next, clampOffset(raw, next, size));
  }

  /// The zoom while two fingers pinch: [start] scaled by [factor] (how much
  /// the fingers have moved apart), with the point of the page that was under
  /// [startFocal] kept under [focal] (the fingers' midpoint now).
  static PageZoom pinched({
    required PageZoom start,
    required Offset startFocal,
    required double factor,
    required Offset focal,
    required Size size,
  }) {
    final scale = (start.scale * factor).clamp(minScale, maxScale).toDouble();
    final held = (startFocal - start.offset) / start.scale;
    return PageZoom(scale, clampOffset(focal - held * scale, scale, size));
  }

  @override
  bool operator ==(Object other) {
    return other is PageZoom && other.scale == scale && other.offset == offset;
  }

  @override
  int get hashCode => Object.hash(scale, offset);
}

/// A sharp picture of the part of a page that is showing while zoomed in.
class ZoomTile {
  final int pageIndex;
  final PageZoom view;
  final Image image;

  const ZoomTile({
    required this.pageIndex,
    required this.view,
    required this.image,
  });

  /// True when the picture shows exactly what is on screen now.
  bool matches(int index, PageZoom current) {
    return pageIndex == index && view == current;
  }
}
