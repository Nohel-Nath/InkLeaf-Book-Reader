import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/draw_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/selection_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_notes_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/page_curl_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/scroll_curl_view.dart';

/// Swipe mode: one page per screen, turned like a paper page.
class ReaderSwipeView extends StatefulWidget {
  final String filePath;

  /// Called with the number of pages once the PDF is open.
  final ValueChanged<int> onReady;

  /// Called with the page number (starting at 1) when the page changes.
  final ValueChanged<int?> onPageChanged;

  /// Called when the PDF could not be opened.
  final VoidCallback onFailed;

  /// Which way pages are dragged: sideways (Swipe) or up and down (Scroll).
  final Axis axis;

  /// When true the pages form one column that scrolls freely (and rolls at
  /// the edges) instead of being turned one at a time.
  final bool continuous;

  /// The zoom the reader asked for, in percent.
  final DataState<int> zoom;

  /// Called with the zoom in percent when the page changes it by itself.
  final ValueChanged<int> onZoomChanged;

  /// The page the controls (previous, next, seekbar) asked for.
  final DataState<PageRequest?> pageRequest;

  final DrawViewModel? draw;

  /// Text selection, or null for none. Only the page-turning views use it.
  final SelectionViewModel? selection;

  /// Voice notes, or null for none. Only the page-turning views use them.
  final VoiceNotesViewModel? voice;

  const ReaderSwipeView({
    required this.filePath,
    required this.onReady,
    required this.onPageChanged,
    required this.onFailed,
    required this.zoom,
    required this.onZoomChanged,
    required this.pageRequest,
    this.axis = Axis.horizontal,
    this.continuous = false,
    super.key,
    this.draw,
    this.selection,
    this.voice,
  });

  @override
  State<ReaderSwipeView> createState() => _ReaderSwipeViewState();
}

class _ReaderSwipeViewState extends State<ReaderSwipeView> {
  // Each outcome is reported once, after the frame that found it.
  bool _readyReported = false;
  bool _failedReported = false;

  // One reference for the life of this view. pdfrx compares references by
  // identity, so making a new one on every build reloads the PDF and throws
  // the page view away, which sent the Reader back to page 1.
  late final PdfDocumentRefFile _documentRef;

  @override
  void initState() {
    super.initState();
    _documentRef = PdfDocumentRefFile(
      widget.filePath,
      useProgressiveLoading: false,
    );
    debugPrint('[Reader] swipe view created for ${widget.filePath}');
  }

  @override
  void dispose() {
    debugPrint('[Reader] swipe view disposed');
    super.dispose();
  }

  void _reportReady(int pages) {
    if (_readyReported) return;
    _readyReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady(pages);
    });
  }

  void _reportFailed() {
    if (_failedReported) return;
    _failedReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFailed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PdfDocumentViewBuilder(
      documentRef: _documentRef,
      builder: (context, document) {
        if (document == null || document.pages.isEmpty) {
          debugPrint('[Reader] swipe view: no document yet, no page view');
          return const SizedBox.shrink();
        }
        _reportReady(document.pages.length);
        if (widget.continuous) {
          return ScrollCurlView(
            document: document,
            onPageChanged: widget.onPageChanged,
          );
        }
        return PageCurlView(
          document: document,
          onPageChanged: widget.onPageChanged,
          zoom: widget.zoom,
          onZoomChanged: widget.onZoomChanged,
          pageRequest: widget.pageRequest,
          axis: widget.axis,
          draw: widget.draw,
          selection: widget.selection,
          voice: widget.voice,
        );
      },
      errorBuilder: (context, error, stackTrace) {
        _reportFailed();
        return const SizedBox.shrink();
      },
    );
  }
}
