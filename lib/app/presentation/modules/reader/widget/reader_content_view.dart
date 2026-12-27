import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/draw_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/selection_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_notes_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_scroll_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_swipe_view.dart';

/// The ways Scroll mode can show pages.
enum _ScrollStyle {
  /// One long column that scrolls freely; the pages roll over at the top and
  /// bottom edges while scrolling fast.
  rollingColumn,

  /// One page at a time, peeled off the bottom edge with an up or down drag.
  verticalPageCurl,

  /// The plain scrolling viewer, with pinch zoom and no page-turn animation.
  classicViewer,
}

/// The book's real pages, from the PDF on the phone.
class ReaderContentView extends StatelessWidget {
  final String filePath;

  /// Called with the number of pages once the PDF is open.
  final ValueChanged<int> onReady;

  /// Called when the page being shown changes.
  final ValueChanged<int?> onPageChanged;

  /// Called when the PDF could not be opened.
  final VoidCallback onFailed;

  final ReadingMode mode;

  /// The zoom the reader asked for, in percent.
  final DataState<int> zoom;

  /// Called with the zoom in percent when the page changes it by itself (a
  /// double tap, or a reset when the page turns).
  final ValueChanged<int> onZoomChanged;

  /// The page the controls (previous, next, seekbar) asked for.
  final DataState<PageRequest?> pageRequest;

  final DrawViewModel? draw;

  /// Text selection, or null for none.
  final SelectionViewModel? selection;

  /// Voice notes, or null for none.
  final VoiceNotesViewModel? voice;

  const ReaderContentView({
    required this.filePath,
    required this.onReady,
    required this.onPageChanged,
    required this.onFailed,
    required this.mode,
    required this.zoom,
    required this.onZoomChanged,
    required this.pageRequest,
    super.key,
    this.draw,
    this.selection,
    this.voice,
  });

  /// How Scroll mode looks. Change this to try the others.
  static const _ScrollStyle _scrollStyle = _ScrollStyle.classicViewer;

  /// Whether [mode] can be drawn on. Swipe can, and so can Scroll with the
  /// current style; the free rolling column has no draw layer.
  static bool supportsDrawing(ReadingMode mode) {
    return mode == ReadingMode.swipe ||
        _scrollStyle == _ScrollStyle.verticalPageCurl ||
        _scrollStyle == _ScrollStyle.classicViewer;
  }

  @override
  Widget build(BuildContext context) {
    if (mode == ReadingMode.swipe) {
      return ReaderSwipeView(
          filePath: filePath,
          onReady: onReady,
          onPageChanged: onPageChanged,
          onFailed: onFailed,
          zoom: zoom,
          onZoomChanged: onZoomChanged,
          pageRequest: pageRequest,
          draw: draw,
          selection: selection,
          voice: voice,
        );
    }
    switch (_scrollStyle) {
      case _ScrollStyle.rollingColumn:
        return ReaderSwipeView(
          filePath: filePath,
          onReady: onReady,
          onPageChanged: onPageChanged,
          onFailed: onFailed,
          zoom: zoom,
          onZoomChanged: onZoomChanged,
          pageRequest: pageRequest,
          continuous: true,
        );
      case _ScrollStyle.verticalPageCurl:
        return ReaderSwipeView(
          filePath: filePath,
          onReady: onReady,
          onPageChanged: onPageChanged,
          onFailed: onFailed,
          zoom: zoom,
          onZoomChanged: onZoomChanged,
          pageRequest: pageRequest,
          axis: Axis.vertical,
          draw: draw,
          selection: selection,
          voice: voice,
        );
      case _ScrollStyle.classicViewer:
        break;
    }
    return ReaderScrollView(
      filePath: filePath,
      onReady: onReady,
      onPageChanged: onPageChanged,
      onFailed: onFailed,
      zoom: zoom,
      onZoomChanged: onZoomChanged,
      pageRequest: pageRequest,
      draw: draw,
      selection: selection,
      voice: voice,
    );
  }
}
