import 'dart:math' as math;

/// Pages stacked in one tall column, each as wide as the screen, with a small
/// gap between them. Positions are in pixels from the top of the column.
class ScrollCurlLayout {
  /// The space between two pages.
  static const double gap = 14;

  final double pageWidth;
  final double pageHeight;
  final int pageCount;

  const ScrollCurlLayout({
    required this.pageWidth,
    required this.pageHeight,
    required this.pageCount,
  });

  /// Pages [width] wide, each [aspect] (height divided by width) tall.
  factory ScrollCurlLayout.fit({
    required double width,
    required double aspect,
    required int pageCount,
  }) {
    return ScrollCurlLayout(
      pageWidth: width,
      pageHeight: width * aspect,
      pageCount: pageCount,
    );
  }

  /// Distance from the top of one page to the top of the next.
  double get step => pageHeight + gap;

  /// The height of the whole column.
  double get contentHeight => pageCount * pageHeight + (pageCount - 1) * gap;

  /// Where page [index] (0-based) starts.
  double pageTop(int index) => index * step;

  /// The page in the middle of a screen [viewHeight] tall scrolled to
  /// [offset].
  int currentPage(double offset, double viewHeight) {
    final index = ((offset + viewHeight / 2) / step).floor();
    return math.max(0, math.min(pageCount - 1, index));
  }

  /// The first and last page that show on screen, counting [margin] pixels
  /// above and below it.
  (int, int) visibleRange(double offset, double viewHeight, double margin) {
    final first = ((offset - margin - pageHeight) / step).floor() + 1;
    final last = ((offset + viewHeight + margin) / step).ceil() - 1;
    return (
      math.max(0, math.min(pageCount - 1, first)),
      math.max(0, math.min(pageCount - 1, last)),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ScrollCurlLayout &&
        other.pageWidth == pageWidth &&
        other.pageHeight == pageHeight &&
        other.pageCount == pageCount;
  }

  @override
  int get hashCode => Object.hash(pageWidth, pageHeight, pageCount);
}

/// Where a point of the flat column is drawn once the column rolls around a
/// cylinder at the top and bottom of the screen.
class RolledPoint {
  /// The height it is drawn at.
  final double y;

  /// How far round the cylinder it is, from 0 (flat) to pi (all the way
  /// round).
  final double angle;

  /// True when it is rolled out of sight.
  final bool hidden;

  const RolledPoint({
    required this.y,
    required this.angle,
    this.hidden = false,
  });

  /// True when the back of the paper faces the reader (past the top of the
  /// cylinder).
  bool get isBack => !hidden && angle > math.pi / 2;
}

/// The column bends away at the top edge and bends in at the bottom edge, as
/// if the paper were rolled over a cylinder of [radius] on each side. With a
/// radius of 0 nothing bends.
class RollEdges {
  final double viewHeight;
  final double radius;

  const RollEdges({required this.viewHeight, required this.radius});

  bool get active => radius > 0.5;

  RolledPoint map(double y) {
    if (!active) return RolledPoint(y: y, angle: 0);

    final topLine = radius;
    final bottomLine = viewHeight - radius;
    if (y < topLine) {
      final angle = (topLine - y) / radius;
      if (angle > math.pi) {
        return RolledPoint(y: topLine, angle: math.pi, hidden: true);
      }
      return RolledPoint(y: topLine - radius * math.sin(angle), angle: angle);
    }
    if (y > bottomLine) {
      final angle = (y - bottomLine) / radius;
      if (angle > math.pi) {
        return RolledPoint(y: bottomLine, angle: math.pi, hidden: true);
      }
      return RolledPoint(
        y: bottomLine + radius * math.sin(angle),
        angle: angle,
      );
    }
    return RolledPoint(y: y, angle: 0);
  }
}
