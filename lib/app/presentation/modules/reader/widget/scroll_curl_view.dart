import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/scroll_curl_layout.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/scroll_curl_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/scroll_curl_painter.dart';

/// Scroll mode: the pages in one long column that scrolls freely. While the
/// reader scrolls fast the pages roll over at the top and bottom edges like
/// paper; when scrolling slows they lie flat again.
class ScrollCurlView extends StatefulWidget {
  final PdfDocument document;

  /// Called with the page number (starting at 1) when the page in the middle
  /// of the screen changes.
  final ValueChanged<int?> onPageChanged;

  const ScrollCurlView({
    required this.document,
    required this.onPageChanged,
    super.key,
  });

  @override
  State<ScrollCurlView> createState() => _ScrollCurlViewState();
}

class _ScrollCurlViewState extends State<ScrollCurlView>
    with SingleTickerProviderStateMixin {
  late final ScrollCurlViewModel _vm = ScrollCurlViewModel(
    document: widget.document,
    onPageChanged: widget.onPageChanged,
  );

  final ScrollController _scroll = ScrollController();

  /// Ticks once per frame while the roll is easing back to flat. It only
  /// provides the frames; how long the easing takes is set in the view model.
  late final AnimationController _relax = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..addListener(_onRelaxTick);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _relax.dispose();
    _scroll.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    _vm.scrolled(_scroll.offset);
    if (!_relax.isAnimating) _relax.repeat();
  }

  void _onRelaxTick() {
    if (!_vm.relax()) _relax.stop();
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final first = widget.document.pages.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = ScrollCurlLayout.fit(
          width: constraints.maxWidth,
          aspect: first.height / first.width,
          pageCount: widget.document.pages.length,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _vm.configure(constraints.biggest, pixelRatio);
        });

        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ScrollCurlPainter(
                    layoutState: _vm.layout,
                    imagesState: _vm.images,
                    scrollState: _vm.scroll,
                    strengthState: _vm.strength,
                  ),
                ),
              ),
            ),
            // The pages are drawn above. This invisible column only gives the
            // scrolling: its touch handling, momentum and edge behaviour.
            Positioned.fill(
              child: SingleChildScrollView(
                controller: _scroll,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: layout.contentHeight,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
