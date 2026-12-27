import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

const Color _lineColor = Color(0xFFE6E2D8);
const Color _titleLineColor = Color(0xFFD2CDC1);

const TextStyle _thumbLabel = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12.5,
  height: 16 / 12.5,
  color: inkSecondary,
);

/// The Pages tab: a grid of three small page sheets per row, numbered, with
/// the page being read outlined. A bookmarked page has a ribbon at its top.
///
/// Each sheet shows the real page, drawn from the book's PDF; until a page is
/// drawn (or if it cannot be) it shows faint lines instead.
///
/// A sliver, so a book with many pages builds only the sheets on screen.
class PageThumbnailGrid extends StatefulWidget {
  /// The book's PDF on the phone.
  final String filePath;
  final int pageCount;
  final int currentPage;
  final Set<int> bookmarkedPages;
  final ValueChanged<int>? onPageSelected;

  const PageThumbnailGrid({
    required this.filePath,
    required this.pageCount,
    required this.currentPage,
    this.bookmarkedPages = const {},
    this.onPageSelected,
    super.key,
  });

  static const int _columns = 3;
  static const double _columnGap = 14;
  static const double _rowGap = 18;
  static const double _sheetAspect = 3 / 4.2;
  static const double _labelGap = 7;
  static const double _labelHeight = 16;

  @override
  State<PageThumbnailGrid> createState() => _PageThumbnailGridState();
}

class _PageThumbnailGridState extends State<PageThumbnailGrid> {
  // One reference for the life of the grid, so the PDF is opened once and
  // every sheet draws from it (pdfrx compares references by identity).
  late final PdfDocumentRefFile _documentRef = PdfDocumentRefFile(
    widget.filePath,
    useProgressiveLoading: false,
  );

  @override
  Widget build(BuildContext context) {
    const columns = PageThumbnailGrid._columns;
    const columnGap = PageThumbnailGrid._columnGap;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final sheetWidth =
            (constraints.crossAxisExtent - columnGap * (columns - 1)) / columns;
        final cellHeight = sheetWidth / PageThumbnailGrid._sheetAspect +
            PageThumbnailGrid._labelGap +
            PageThumbnailGrid._labelHeight;
        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: PageThumbnailGrid._rowGap,
            crossAxisSpacing: columnGap,
            mainAxisExtent: cellHeight,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final page = index + 1;
              final onSelected = widget.onPageSelected;
              return _Thumbnail(
                documentRef: _documentRef,
                page: page,
                isCurrent: page == widget.currentPage,
                isBookmarked: widget.bookmarkedPages.contains(page),
                onTap: onSelected == null ? null : () => onSelected(page),
              );
            },
            childCount: widget.pageCount,
          ),
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final PdfDocumentRefFile documentRef;
  final int page;
  final bool isCurrent;
  final bool isBookmarked;
  final VoidCallback? onTap;

  const _Thumbnail({
    required this.documentRef,
    required this.page,
    required this.isCurrent,
    required this.isBookmarked,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isCurrent,
      label: 'Page $page',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: PageThumbnailGrid._sheetAspect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: paperColor,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isCurrent
                      ? [
                          const BoxShadow(
                            color: brandPrimary,
                            spreadRadius: 3,
                          ),
                          BoxShadow(
                            color: brandPrimary.withValues(alpha: 0.6),
                            offset: const Offset(0, 10),
                            blurRadius: 20,
                            spreadRadius: -10,
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: shadowTint.withValues(alpha: 0.2),
                            offset: const Offset(0, 4),
                            blurRadius: 14,
                            spreadRadius: -6,
                          ),
                        ],
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: PdfDocumentViewBuilder(
                          documentRef: documentRef,
                          builder: (context, document) {
                            if (document == null ||
                                page > document.pages.length) {
                              return const _SheetPlaceholder();
                            }
                            return PdfPageView(
                              document: document,
                              pageNumber: page,
                              maximumDpi: 150,
                              alignment: Alignment.topCenter,
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              const _SheetPlaceholder(),
                        ),
                      ),
                    ),
                    if (isBookmarked)
                      Positioned(
                        top: 0,
                        right: 8,
                        width: 10,
                        height: 16,
                        child: ClipPath(
                          clipper: _RibbonClipper(),
                          child: const ColoredBox(color: brandPrimary),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PageThumbnailGrid._labelGap),
            Text(
              '$page',
              style: _thumbLabel.copyWith(
                color: isCurrent ? brandPrimary : inkSecondary,
                fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sheet before its page is drawn, or when it cannot be.
class _SheetPlaceholder extends StatelessWidget {
  const _SheetPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      child: _SheetLines(),
    );
  }
}

/// The faint lines that stand for text on a small page sheet: a short darker
/// title line, then lines of different lengths.
class _SheetLines extends StatelessWidget {
  const _SheetLines();

  // Width of each body line as a share of the sheet, in order.
  static const List<double> _widths = [1, 1, 0.85, 1, 1, 0.7, 1];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line(0.6, height: 4, color: _titleLineColor, gap: 9),
        for (final width in _widths) _line(width),
      ],
    );
  }

  Widget _line(
    double width, {
    double height = 3,
    Color color = _lineColor,
    double gap = 6,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: FractionallySizedBox(
        widthFactor: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
          child: SizedBox(height: height),
        ),
      ),
    );
  }
}

/// The bookmark ribbon: a rectangle with a notch cut into its bottom edge.
class _RibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.5, size.height * 0.72)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_RibbonClipper oldClipper) => false;
}
