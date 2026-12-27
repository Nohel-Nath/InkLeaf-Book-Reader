import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/use_case/add_annotation_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_annotations_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_annotation_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_mode.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/annotation_painter.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/utils/annotation_failure_message.dart';

/// A text box or sticky note whose words the reader still has to type.
class TextRequest {
  final int page;
  final InkPoint at;
  final bool isNote;

  const TextRequest({
    required this.page,
    required this.at,
    required this.isNote,
  });
}

/// One undoable action: marks that were added, or marks that were erased.
class _HistoryStep {
  final bool added;
  final List<AnnotationEntity> marks;

  const _HistoryStep({required this.added, required this.marks});
}

/// Draw mode of the Reader: the tool and colours, the reader's marks on the
/// book, the mark being drawn right now, and undo and redo.
///
/// A mark appears on the page at once and is saved in the background; one that
/// could not be saved shows a red dot until [retry] sends it again.
class DrawViewModel extends ViewModel {
  final String bookId;

  DrawViewModel(this.bookId);

  final GetAnnotationsUseCase _getAnnotations = getIt<GetAnnotationsUseCase>();
  final AddAnnotationUseCase _addAnnotation = getIt<AddAnnotationUseCase>();
  final RemoveAnnotationUseCase _removeAnnotation =
      getIt<RemoveAnnotationUseCase>();

  /// Two points of a pen stroke closer than this (in pixels on the page) are
  /// one point.
  static const double _minStepPixels = 1.5;

  /// A line, rectangle or circle dragged less than this is a stray tap.
  static const double _minShapePixels = 6;

  late final MutableState<ReaderMode> mode =
      createMutableState<ReaderMode>(initialValue: ReaderMode.read);

  late final MutableState<DrawTool> tool =
      createMutableState<DrawTool>(initialValue: DrawTool.pen);

  /// Index into `inkPalette`.
  late final MutableState<int> inkIndex =
      createMutableState<int>(initialValue: 0);

  /// The size slider, 1 to 12.
  late final MutableState<double> strokeSize =
      createMutableState<double>(initialValue: 3);

  /// The opacity slider, 10 to 100 percent.
  late final MutableState<double> strokeOpacity =
      createMutableState<double>(initialValue: 100);

  /// The reader's marks in this book.
  late final MutableState<List<AnnotationEntity>> marks =
      createMutableState<List<AnnotationEntity>>(initialValue: const []);

  /// The mark being drawn under the finger, or null.
  late final MutableState<AnnotationEntity?> liveMark =
      createMutableState<AnnotationEntity?>(initialValue: null);

  late final MutableState<bool> canUndo =
      createMutableState<bool>(initialValue: false);

  late final MutableState<bool> canRedo =
      createMutableState<bool>(initialValue: false);

  /// Set when a text box or sticky note was placed and its words are needed.
  late final MutableState<TextRequest?> textRequest =
      createMutableState<TextRequest?>(initialValue: null);

  /// A message about a mark that could not be loaded, saved or removed. Set
  /// with forceUpdate, so the same message shows again for a new failure.
  late final MutableState<String?> saveError =
      createMutableState<String?>(initialValue: null);

  int _lastKey = 0;
  bool _disposed = false;
  bool _loadFailed = false;

  // The mark being drawn.
  bool _active = false;
  int _page = 1;
  Size _pageSize = Size.zero;
  double _scale = 1;
  final List<InkPoint> _stroke = [];
  InkPoint? _textAt;
  List<AnnotationEntity> _erased = [];

  /// The saves still running, by mark key. The value is the database id, or
  /// null if the save failed.
  final Map<int, Future<String?>> _inflight = {};

  final List<_HistoryStep> _undo = [];
  final List<_HistoryStep> _redo = [];

  bool get isDrawing => mode.value == ReaderMode.draw;

  // ------------------------------------------------------------ panel

  void startDrawing() => mode.value = ReaderMode.draw;

  void finishDrawing() {
    cancelMark();
    mode.value = ReaderMode.read;
  }

  void selectTool(DrawTool value) {
    final wasMarker = tool.value == DrawTool.marker;
    tool.value = value;
    // The marker is see-through by nature; the other tools are solid.
    if (value == DrawTool.marker && !wasMarker) strokeOpacity.value = 40;
    if (value != DrawTool.marker && wasMarker) strokeOpacity.value = 100;
  }

  void selectInk(int index) => inkIndex.value = index;

  void setStrokeSize(double value) => strokeSize.value = value;

  void setStrokeOpacity(double value) => strokeOpacity.value = value;

  // ----------------------------------------------------------- loading

  /// Fetches all of the reader's marks in the book in one request.
  Future<void> load() async {
    final result = await _getAnnotations(bookId);
    if (_disposed) return;
    switch (result) {
      case Ok(:final value):
        _loadFailed = false;
        final loaded = [
          for (final mark in value) mark.copyWith(key: ++_lastKey),
        ];
        // Anything drawn while this was loading stays on top.
        marks.value = [...loaded, ...marks.value];
        debugPrint('[Draw] ${loaded.length} marks loaded');
      case Error(:final error):
        debugPrint('[Draw] could not load the marks: $error');
        _loadFailed = true;
        saveError.forceUpdate(annotationErrorMessage(error));
    }
  }

  /// Sends again everything that failed: the load, and every unsaved mark.
  Future<void> retry() async {
    if (_loadFailed) await load();
    final failed = [
      for (final mark in marks.value)
        if (mark.sync == AnnotationSync.failed) mark,
    ];
    for (final mark in failed) {
      final pending = mark.copyWith(sync: AnnotationSync.pending);
      _update(mark.key, (_) => pending);
      _insert(pending);
    }
  }

  // ---------------------------------------------------------- drawing

  /// A finger went down on [page] at [at]. [pageSize] is the size of the page
  /// in pixels at 100% zoom, and [scale] the zoom (1 is 100%).
  void beginMark({
    required int page,
    required InkPoint at,
    required Size pageSize,
    required double scale,
  }) {
    _active = true;
    _page = page;
    _pageSize = pageSize;
    _scale = scale;
    final point = _rounded(at);
    _stroke
      ..clear()
      ..add(point);

    final current = tool.value;
    switch (current) {
      case DrawTool.eraser:
        _erased = [];
        _eraseAt(point);
      case DrawTool.textBox:
      case DrawTool.stickyNote:
        _textAt = point;
      default:
        liveMark.value = _build(current, [point]);
    }
  }

  void moveMark(InkPoint at) {
    if (!_active) return;
    final point = _rounded(at);
    final current = tool.value;
    switch (current) {
      case DrawTool.eraser:
        _eraseAt(point);
      case DrawTool.pen:
      case DrawTool.marker:
        final last = _stroke.last;
        final dx = (point.x - last.x) * _pageSize.width;
        final dy = (point.y - last.y) * _pageSize.height;
        final minStep = _minStepPixels / _scale;
        if (dx * dx + dy * dy < minStep * minStep) return;
        _stroke.add(point);
        liveMark.value = _build(current, _stroke);
      case DrawTool.line:
      case DrawTool.arrow:
      case DrawTool.rectangle:
      case DrawTool.circle:
        liveMark.value = _build(current, [_stroke.first, point]);
      default:
        break;
    }
  }

  /// The finger lifted: the mark is finished and saved (one insert per mark).
  void endMark() {
    if (!_active) return;
    _active = false;
    final current = tool.value;
    switch (current) {
      case DrawTool.eraser:
        _finishErasing();
      case DrawTool.textBox:
      case DrawTool.stickyNote:
        final at = _textAt;
        _textAt = null;
        if (at != null) {
          textRequest.value = TextRequest(
            page: _page,
            at: at,
            isNote: current == DrawTool.stickyNote,
          );
        }
      default:
        final mark = liveMark.value;
        liveMark.value = null;
        if (mark != null && _isWorthKeeping(mark)) _addNew(mark);
    }
  }

  /// The touch was taken over (a second finger came down): the mark being
  /// drawn is dropped. Marks already erased stay erased, and can be undone.
  void cancelMark() {
    if (!_active) return;
    _active = false;
    liveMark.value = null;
    _textAt = null;
    _finishErasing();
  }

  /// The reader typed (or cancelled) the words of a text box or sticky note.
  void commitText(TextRequest request, String? text) {
    textRequest.value = null;
    final clean = text?.trim();
    if (clean == null || clean.isEmpty) return;
    _page = request.page;
    final drawTool = request.isNote ? DrawTool.stickyNote : DrawTool.textBox;
    _addNew(_build(drawTool, [request.at], text: clean));
  }

  /// Turns selected text into a highlight, underline or strikethrough in the
  /// highlighter colour [colorIndex]. [points] are the corners of the selected
  /// lines (top left, bottom right, for each line) and [text] the words.
  ///
  /// A highlight is the colour itself, see-through over the text. An
  /// underline or strikethrough is a thin line, so it takes the matching
  /// stronger ink colour to stay easy to see.
  void addTextMark({
    required AnnotationType type,
    required int page,
    required List<InkPoint> points,
    required String text,
    required int colorIndex,
  }) {
    final isHighlight = type == AnnotationType.highlight;
    final color = isHighlight
        ? highlightPalette[colorIndex]
        : inkPalette[(colorIndex + 1) % inkPalette.length];
    _addNew(
      AnnotationEntity(
        id: '',
        page: page,
        type: type,
        color: color.toARGB32() & 0xFFFFFF,
        strokeWidth: 2,
        opacity: isHighlight ? 0.55 : 1,
        points: points,
        text: text,
        createdAt: DateTime.now(),
      ),
    );
  }

  // ------------------------------------------------------ undo / redo

  void undo() {
    if (_undo.isEmpty) return;
    final step = _undo.removeLast();
    _apply(step, undoing: true);
    _redo.add(step);
    _syncHistory();
  }

  void redo() {
    if (_redo.isEmpty) return;
    final step = _redo.removeLast();
    _apply(step, undoing: false);
    _undo.add(step);
    _syncHistory();
  }

  void _apply(_HistoryStep step, {required bool undoing}) {
    // Undoing an add and redoing an erase both take the marks away.
    final remove = step.added == undoing;
    if (remove) {
      _removeByKeys({for (final mark in step.marks) mark.key});
    } else {
      for (final mark in step.marks) {
        _addBack(mark);
      }
    }
  }

  void _record(_HistoryStep step) {
    _undo.add(step);
    _redo.clear();
    _syncHistory();
  }

  void _syncHistory() {
    canUndo.value = _undo.isNotEmpty;
    canRedo.value = _redo.isNotEmpty;
  }

  // ------------------------------------------------------- the marks

  AnnotationEntity _build(
    DrawTool drawTool,
    List<InkPoint> points, {
    String? text,
  }) {
    return AnnotationEntity(
      id: '',
      page: _page,
      type: drawTool.annotationType!,
      color: inkPalette[inkIndex.value].toARGB32() & 0xFFFFFF,
      strokeWidth: strokeSize.value,
      opacity: strokeOpacity.value / 100,
      points: points,
      text: text,
      createdAt: DateTime.now(),
    );
  }

  bool _isWorthKeeping(AnnotationEntity mark) {
    final isStroke =
        mark.type == AnnotationType.pen || mark.type == AnnotationType.marker;
    if (isStroke) return true; // a single point is a dot
    if (mark.points.length < 2) return false;
    final a = mark.points.first;
    final b = mark.points.last;
    final dx = (b.x - a.x) * _pageSize.width;
    final dy = (b.y - a.y) * _pageSize.height;
    final min = _minShapePixels / _scale;
    return dx * dx + dy * dy >= min * min;
  }

  /// Puts a finished mark on the page and sends it to the database.
  void _addNew(AnnotationEntity draft) {
    final mark = draft.copyWith(
      key: ++_lastKey,
      points: List<InkPoint>.of(draft.points),
      sync: AnnotationSync.pending,
    );
    marks.value = [...marks.value, mark];
    _insert(mark);
    _record(_HistoryStep(added: true, marks: [mark]));
  }

  /// Puts back a mark that was undone (or whose erase was undone): it gets a
  /// new row in the database.
  void _addBack(AnnotationEntity old) {
    final mark = old.copyWith(id: '', sync: AnnotationSync.pending);
    marks.value = [...marks.value, mark];
    _insert(mark);
  }

  void _update(
    int key,
    AnnotationEntity Function(AnnotationEntity mark) change,
  ) {
    if (!marks.value.any((mark) => mark.key == key)) return;
    marks.value = [
      for (final mark in marks.value) mark.key == key ? change(mark) : mark,
    ];
  }

  // ------------------------------------------------------- erasing

  void _eraseAt(InkPoint at) {
    final slop = (8 + strokeSize.value * 2) / _scale;
    final pageRect = Offset.zero & _pageSize;
    final point = Offset(at.x * _pageSize.width, at.y * _pageSize.height);
    // Only the mark drawn last under the finger goes.
    final hit = marks.value
        .where(
          (mark) =>
              mark.page == _page &&
              AnnotationPainter.hits(mark, pageRect, point, slop),
        )
        .lastOrNull;
    if (hit == null) return;
    _erased.add(hit);
    _removeByKeys({hit.key});
  }

  void _finishErasing() {
    if (_erased.isEmpty) return;
    _record(_HistoryStep(added: false, marks: _erased));
    _erased = [];
  }

  // -------------------------------------------------------- saving

  /// Takes the marks with these keys off the page and out of the database.
  void _removeByKeys(Set<int> keys) {
    final removed = [
      for (final mark in marks.value)
        if (keys.contains(mark.key)) mark,
    ];
    if (removed.isEmpty) return;
    marks.value = [
      for (final mark in marks.value)
        if (!keys.contains(mark.key)) mark,
    ];
    for (final mark in removed) {
      unawaited(_deleteRemote(mark));
    }
  }

  Future<void> _deleteRemote(AnnotationEntity mark) async {
    var id = mark.id;
    // Still being saved: wait for the database id it gets.
    final inflight = _inflight[mark.key];
    if (inflight != null) id = await inflight ?? '';
    if (id.isEmpty) return; // never reached the database
    final result = await _removeAnnotation(id);
    if (result case Error(:final error)) {
      debugPrint('[Draw] could not remove a mark: $error');
      if (!_disposed) saveError.forceUpdate(annotationErrorMessage(error));
    }
  }

  void _insert(AnnotationEntity mark) {
    final future = _insertNow(mark);
    _inflight[mark.key] = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_inflight[mark.key], future)) {
          _inflight.remove(mark.key);
        }
      }),
    );
  }

  Future<String?> _insertNow(AnnotationEntity mark) async {
    final result = await _addAnnotation(bookId: bookId, annotation: mark);
    switch (result) {
      case Ok(:final value):
        _update(
          mark.key,
          (m) => m.copyWith(id: value.id, sync: AnnotationSync.saved),
        );
        return value.id;
      case Error(:final error):
        debugPrint('[Draw] could not save a mark: $error');
        _update(mark.key, (m) => m.copyWith(sync: AnnotationSync.failed));
        if (!_disposed) saveError.forceUpdate(annotationErrorMessage(error));
        return null;
    }
  }

  // ---------------------------------------------------------- misc

  InkPoint _rounded(InkPoint p) => InkPoint(_round4(p.x), _round4(p.y));

  double _round4(double v) => (v * 10000).roundToDouble() / 10000;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
