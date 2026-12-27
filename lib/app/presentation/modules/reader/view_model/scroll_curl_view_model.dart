import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/scroll_curl_layout.dart';

/// The state behind the scrolling page column: how far it is scrolled, the
/// pictures of the pages near the screen, and how strongly the column is
/// rolling right now.
class ScrollCurlViewModel extends ViewModel {
  /// How many pages beyond the visible ones are kept in memory.
  static const int _keepAround = 2;

  /// The scrolling speed (pixels per second) at which the roll is strongest.
  static const double _fullRollSpeed = 2200;

  /// How long a full roll takes to ease back to flat, in seconds, whatever
  /// the frame rate of the phone.
  static const double _relaxSeconds = 1.2;

  /// The roll counts as flat below this strength.
  static const double _flatBelow = 0.02;

  /// The corner radius of a page, in logical pixels.
  static const double _pageCorner = 12;

  final PdfDocument document;
  final ValueChanged<int?> onPageChanged;

  ScrollCurlViewModel({required this.document, required this.onPageChanged});

  /// The size of a page and of the column, null until the screen size is
  /// known.
  late final MutableState<ScrollCurlLayout?> layout =
      createMutableState<ScrollCurlLayout?>(initialValue: null);

  /// The drawn pictures of nearby pages, by page index.
  late final MutableState<Map<int, ui.Image>> images =
      createMutableState<Map<int, ui.Image>>(initialValue: const {});

  /// How far the column is scrolled, in pixels.
  late final MutableState<double> scroll = createMutableState<double>(
    initialValue: 0,
  );

  /// How strongly the column rolls at the edges, from 0 (flat) to 1. It rises
  /// with the scrolling speed and settles back to 0 when scrolling slows.
  late final MutableState<double> strength = createMutableState<double>(
    initialValue: 0,
  );

  ui.Size _viewport = ui.Size.zero;
  double _pixelRatio = 1;
  int _generation = 0;
  bool _disposed = false;
  final Set<int> _loading = {};

  int _page = 0;
  bool _hasLast = false;
  double _lastOffset = 0;
  int _lastMicros = 0;

  /// When [relax] last ran, or null when the roll is flat.
  int? _lastRelaxMicros;
  final Stopwatch _clock = Stopwatch()..start();

  int get pageCount => document.pages.length;

  /// Tells the view model how big the screen is. Pictures are drawn again when
  /// the pages change size.
  void configure(ui.Size viewport, double pixelRatio) {
    final first = document.pages.first;
    final next = ScrollCurlLayout.fit(
      width: viewport.width,
      aspect: first.height / first.width,
      pageCount: pageCount,
    );
    final ratio = math.min(pixelRatio, 2.5);
    final sameLayout = next == layout.value && ratio == _pixelRatio;
    _viewport = viewport;
    if (sameLayout) {
      _ensureImages();
      return;
    }
    _pixelRatio = ratio;
    _generation++;
    _loading.clear();
    final old = images.value.values.toList();
    images.value = const {};
    for (final image in old) {
      image.dispose();
    }
    layout.value = next;
    _ensureImages();
  }

  /// The column was scrolled to [offset].
  void scrolled(double offset) {
    final micros = _clock.elapsedMicroseconds;
    if (_hasLast) {
      final elapsed = micros - _lastMicros;
      if (elapsed < 2000) {
        scroll.value = offset;
        return;
      }
      final speed = (offset - _lastOffset).abs() / (elapsed / 1000000);
      final target = (speed / _fullRollSpeed).clamp(0.0, 1.0).toDouble();
      if (target > strength.value) {
        strength.value += (target - strength.value) * 0.4;
      }
    }
    _hasLast = true;
    _lastOffset = offset;
    _lastMicros = micros;
    scroll.value = offset;

    final current = layout.value;
    if (current != null) {
      final page = current.currentPage(offset, _viewport.height);
      if (page != _page) {
        _page = page;
        onPageChanged(page + 1);
      }
    }
    _ensureImages();
  }

  /// Eases the roll back towards flat, over [_relaxSeconds] for a full roll.
  /// Called once per frame; the step follows the time since the last call, so
  /// the length does not depend on the frame rate. Returns false once flat.
  bool relax() {
    final now = _clock.elapsedMicroseconds;
    final last = _lastRelaxMicros;
    _lastRelaxMicros = now;
    // The first frame of a new easing, or a frame that was held up, counts as
    // one ordinary frame.
    final seconds = last == null
        ? 1 / 60
        : math.min((now - last) / 1000000, 0.05).toDouble();

    final next = strength.value * math.pow(_flatBelow, seconds / _relaxSeconds);
    if (next < _flatBelow) {
      strength.value = 0;
      _lastRelaxMicros = null;
      return false;
    }
    strength.value = next.toDouble();
    return true;
  }

  Future<void> _ensureImages() async {
    final current = layout.value;
    if (current == null || _viewport.isEmpty) return;
    final (first, last) = current.visibleRange(
      scroll.value,
      _viewport.height,
      0,
    );
    final wanted = [for (var i = first; i <= last; i++) i, first - 1, last + 1];
    for (final index in wanted) {
      if (index < 0 || index >= pageCount) continue;
      if (images.value.containsKey(index) || !_loading.add(index)) continue;
      unawaited(_load(index, current));
    }
    _evictFarPages(first, last);
  }

  Future<void> _load(int index, ScrollCurlLayout forLayout) async {
    final generation = _generation;
    try {
      final rendered = await document.pages[index].render(
        fullWidth: forLayout.pageWidth * _pixelRatio,
        fullHeight: forLayout.pageHeight * _pixelRatio,
      );
      if (rendered == null) return;
      final raw = await rendered.createImage();
      rendered.dispose();
      final image = await _roundCorners(raw, _pageCorner * _pixelRatio);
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

  /// A copy of [source] with transparent rounded corners. [source] is
  /// disposed.
  static Future<ui.Image> _roundCorners(ui.Image source, double radius) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final bounds = ui.Rect.fromLTWH(
      0,
      0,
      source.width.toDouble(),
      source.height.toDouble(),
    );
    canvas.clipRRect(
      ui.RRect.fromRectAndRadius(bounds, ui.Radius.circular(radius)),
    );
    canvas.drawImage(source, ui.Offset.zero, ui.Paint());
    final picture = recorder.endRecording();
    final result = await picture.toImage(source.width, source.height);
    picture.dispose();
    source.dispose();
    return result;
  }

  void _evictFarPages(int first, int last) {
    final far = images.value.keys
        .where((i) => i < first - _keepAround || i > last + _keepAround)
        .toList();
    if (far.isEmpty) return;
    final kept = {...images.value};
    for (final index in far) {
      kept.remove(index)?.dispose();
    }
    images.value = kept;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final image in images.value.values) {
      image.dispose();
    }
    super.dispose();
  }
}
