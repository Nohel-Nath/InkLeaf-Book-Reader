import 'package:flutter/painting.dart';

class PageInkGeometry {
  const PageInkGeometry._();

  /// Where the whole PDF page sits inside the card of size [area] at 100%
  /// zoom: as large as fits, centred (the same as the page picture is drawn).
  static Rect pageRect(Size area, double pageWidth, double pageHeight) {
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(pageWidth, pageHeight),
      area,
    ).destination;
    return Alignment.center.inscribe(fitted, Offset.zero & area);
  }
}
