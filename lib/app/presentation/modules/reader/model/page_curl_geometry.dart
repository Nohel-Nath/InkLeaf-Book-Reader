import 'dart:typed_data';
import 'dart:ui';

/// A page that is being turned: which page is lifted, which one it uncovers,
/// where the lifted page is attached, and where its corner is being held.
///
/// All positions are in the page's own coordinates (0,0 is the page's top
/// left corner).
class CurlState {
  /// The page being lifted (0-based).
  final int topIndex;

  /// The page it uncovers (0-based).
  final int underIndex;

  /// True when turning to the next page, false when going back.
  final bool forward;

  /// The corner the page is attached to.
  final Offset corner;

  /// Where that corner is being held. Equal to [corner] when the page lies
  /// flat.
  final Offset point;

  const CurlState({
    required this.topIndex,
    required this.underIndex,
    required this.forward,
    required this.corner,
    required this.point,
  });

  CurlState withPoint(Offset value) {
    return CurlState(
      topIndex: topIndex,
      underIndex: underIndex,
      forward: forward,
      corner: corner,
      point: value,
    );
  }
}

/// The crease of a turning page: the line halfway between the corner and the
/// point it is held at.
class CurlFold {
  /// A point on the crease.
  final Offset mid;

  /// Unit vector from the corner towards the held point.
  final Offset dir;

  const CurlFold._(this.mid, this.dir);

  /// The fold for [corner] held at [point], or null when they (almost)
  /// coincide, which means the page lies flat.
  static CurlFold? from(Offset corner, Offset point) {
    final delta = point - corner;
    final length = delta.distance;
    if (length < 0.5) return null;
    return CurlFold._((corner + point) / 2, delta / length);
  }

  /// Positive on the side that stays put, negative on the side that is lifted.
  double side(Offset p) {
    final v = p - mid;
    return v.dx * dir.dx + v.dy * dir.dy;
  }

  /// Where [p] lands when the lifted side is folded over the crease.
  Offset reflect(Offset p) => p - dir * (2 * side(p));

  /// The 4x4 matrix (for Canvas.transform) that folds points over the crease.
  Float64List get reflectionMatrix {
    final k = 2 * (mid.dx * dir.dx + mid.dy * dir.dy);
    return Float64List.fromList([
      1 - 2 * dir.dx * dir.dx, -2 * dir.dx * dir.dy, 0, 0, //
      -2 * dir.dx * dir.dy, 1 - 2 * dir.dy * dir.dy, 0, 0, //
      0, 0, 1, 0, //
      k * dir.dx, k * dir.dy, 0, 1,
    ]);
  }

  /// The part of [polygon] on the staying side ([stationary] true) or on the
  /// lifted side (false).
  List<Offset> clip(List<Offset> polygon, {required bool stationary}) {
    final sign = stationary ? 1.0 : -1.0;
    final result = <Offset>[];
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i];
      final b = polygon[(i + 1) % polygon.length];
      final da = sign * side(a);
      final db = sign * side(b);
      if (da >= 0) result.add(a);
      if ((da >= 0) != (db >= 0)) {
        result.add(Offset.lerp(a, b, da / (da - db))!);
      }
    }
    return result;
  }
}
