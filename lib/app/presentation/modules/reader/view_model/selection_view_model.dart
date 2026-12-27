import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_selection.dart';

/// The text of one page and where each character sits on it, in the same 0 to
/// 1 positions the marks use.
class _PageText {
  final String text;

  /// One rectangle per character, or null for a character with no size.
  final List<Rect?> rects;

  /// The page's size in points, to weigh across and down equally.
  final Size size;

  const _PageText(this.text, this.rects, this.size);

  bool get isEmpty => !rects.any((rect) => rect != null);

  /// The character nearest to [at], or null if the page has none. With
  /// [within] (in points) a character farther away than that does not count.
  int? nearest(InkPoint at, {double? within}) {
    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < rects.length; i++) {
      final rect = rects[i];
      if (rect == null) continue;
      final dx = math.max(math.max(rect.left - at.x, at.x - rect.right), 0.0);
      final dy = math.max(math.max(rect.top - at.y, at.y - rect.bottom), 0.0);
      final distance = dx * size.width * dx * size.width +
          dy * size.height * dy * size.height;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    if (best != null && within != null && bestDistance > within * within) {
      return null;
    }
    return best;
  }
}

/// Selecting text on a page: a long press starts it, dragging stretches it,
/// and the selection stays until the reader touches the page again. The
/// selection menu then turns it into a highlight, underline or strikethrough.
class SelectionViewModel extends ViewModel {
  /// How many pages of text are kept ready.
  static const int _keepPages = 8;

  /// How close (in points on the page) a long press must be to a word to
  /// start selecting it.
  static const double _startWithin = 28;

  /// The text being selected, or null.
  late final MutableState<PageSelection?> selection =
      createMutableState<PageSelection?>(initialValue: null);

  /// Index into `highlightPalette` for the next highlight, underline or
  /// strikethrough.
  late final MutableState<int> colorIndex =
      createMutableState<int>(initialValue: 0);

  /// A short message for the reader (no text on this page, text copied). Set
  /// with forceUpdate, so the same message shows again.
  late final MutableState<String?> notice =
      createMutableState<String?>(initialValue: null);

  final Map<int, _PageText> _texts = {};
  final Map<int, Future<_PageText?>> _loading = {};

  // The selection being made.
  int _token = 0;
  _PageText? _active;
  int? _page;
  int? _anchor;
  InkPoint? _latest;
  bool _disposed = false;

  void selectColor(int index) => colorIndex.value = index;

  /// Reads the text of [page] ahead of a long press, so selecting starts at
  /// once.
  Future<void> preload(PdfPage page) => _textOf(page);

  /// A long press at [at] on [page]: starts a selection at the nearest word.
  Future<void> begin(PdfPage page, InkPoint at) async {
    final token = ++_token;
    _active = null;
    _anchor = null;
    _latest = at;
    selection.value = null;

    final text = await _textOf(page);
    if (_disposed || token != _token) return;
    if (text == null || text.isEmpty) {
      notice.forceUpdate(
        'This page has no text to select. Use Draw and the Marker instead.',
      );
      return;
    }
    // A long press on empty margin selects nothing.
    final index = text.nearest(at, within: _startWithin);
    if (index == null) return;
    HapticFeedback.selectionClick();
    _active = text;
    _page = page.pageNumber;
    _anchor = index;
    // The finger may already have moved while the text was loading.
    final latest = _latest ?? at;
    _apply(text.nearest(latest) ?? index);
  }

  /// The finger moved to [at] while still pressed.
  void extend(InkPoint at) {
    _latest = at;
    final text = _active;
    if (text == null || _anchor == null) return;
    final index = text.nearest(at);
    if (index != null) _apply(index);
  }

  /// Drops the selection (a touch elsewhere, another page, or the mark made).
  void clear() {
    _token++;
    _active = null;
    _anchor = null;
    _latest = null;
    selection.value = null;
  }

  /// Puts the selected words on the clipboard.
  Future<void> copy() async {
    final current = selection.value;
    if (current == null) return;
    await Clipboard.setData(ClipboardData(text: current.text));
    if (!_disposed) notice.forceUpdate('Copied');
  }

  void _apply(int index) {
    final text = _active;
    final anchor = _anchor;
    final page = _page;
    if (text == null || anchor == null || page == null) return;
    final from = math.min(anchor, index);
    final to = math.max(anchor, index);

    final words = text.text
        .substring(from, math.min(to + 1, text.text.length))
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (words.isEmpty) {
      selection.value = null;
      return;
    }

    // One rectangle per line: characters follow reading order, so a character
    // that no longer overlaps the line being built starts the next one.
    final lines = <Rect>[];
    Rect? line;
    for (var i = from; i <= to && i < text.rects.length; i++) {
      final rect = text.rects[i];
      if (rect == null) continue;
      if (line != null && _sameLine(line, rect)) {
        line = line.expandToInclude(rect);
      } else {
        if (line != null) lines.add(line);
        line = rect;
      }
    }
    if (line != null) lines.add(line);

    selection.value = PageSelection(
      page: page,
      points: [
        for (final rect in lines) ...[
          InkPoint(rect.left, rect.top),
          InkPoint(rect.right, rect.bottom),
        ],
      ],
      text: words,
    );
  }

  /// Two character boxes are on the same line when they overlap by more than
  /// half the height of the smaller one.
  bool _sameLine(Rect line, Rect rect) {
    final overlap =
        math.min(line.bottom, rect.bottom) - math.max(line.top, rect.top);
    final smaller = math.min(line.height, rect.height);
    return smaller > 0 && overlap > smaller * 0.5;
  }

  Future<_PageText?> _textOf(PdfPage page) {
    final key = page.pageNumber;
    final ready = _texts[key];
    if (ready != null) return Future.value(ready);
    // A block body: an arrow returning remove() would hand back this very
    // future, and whenComplete would then wait on itself.
    return _loading[key] ??= _load(page).whenComplete(() {
      _loading.remove(key);
    });
  }

  Future<_PageText?> _load(PdfPage page) async {
    try {
      final structured = await page.loadStructuredText();
      final count = math.min(
        structured.fullText.length,
        structured.charRects.length,
      );
      final rects = <Rect?>[];
      for (var i = 0; i < count; i++) {
        final box = structured.charRects[i];
        if (box.isEmpty) {
          rects.add(null);
          continue;
        }
        final flat = box.toRect(page: page);
        rects.add(
          Rect.fromLTRB(
            (flat.left / page.width).clamp(0.0, 1.0).toDouble(),
            (flat.top / page.height).clamp(0.0, 1.0).toDouble(),
            (flat.right / page.width).clamp(0.0, 1.0).toDouble(),
            (flat.bottom / page.height).clamp(0.0, 1.0).toDouble(),
          ),
        );
      }
      final result = _PageText(
        structured.fullText.substring(0, count),
        rects,
        Size(page.width, page.height),
      );
      if (_texts.length >= _keepPages) _texts.remove(_texts.keys.first);
      _texts[page.pageNumber] = result;
      return result;
    } catch (error) {
      debugPrint('[Selection] could not read the text of page '
          '${page.pageNumber}: $error');
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
