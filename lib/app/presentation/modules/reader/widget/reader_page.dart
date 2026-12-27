import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_path_parser.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The book page on its paper card. It shows a sample page (a highlight, an
/// underline, a circled formula with a handwritten note, a sticky note), scaled
/// by [zoom]. In draw mode a pen stroke in [liveStrokeColor] is drawn near the
/// bottom.
class ReaderPage extends StatelessWidget {
  final int page;

  /// 1.0 is 100 %.
  final double zoom;

  /// Shows the last sentence of the second paragraph as selected text.
  final bool isTextSelected;
  final Color? liveStrokeColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ReaderPage({
    required this.page,
    required this.zoom,
    required this.isTextSelected,
    this.liveStrokeColor,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paperColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
          BoxShadow(
            color: Color(0x593C321E),
            offset: Offset(0, 18),
            blurRadius: 34,
            spreadRadius: -18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Stack(
            children: [
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // The text is laid out at 1/zoom of the width and then
                    // scaled up, so zooming keeps the line breaks of the
                    // design.
                    final width = constraints.maxWidth / zoom;
                    return OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: width,
                      maxWidth: width,
                      minHeight: 0,
                      maxHeight: double.infinity,
                      child: Transform.scale(
                        scale: zoom,
                        alignment: Alignment.topLeft,
                        child: _PageContent(isTextSelected: isTextSelected),
                      ),
                    );
                  },
                ),
              ),
              if (liveStrokeColor != null)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 46,
                  height: 30,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _LiveStrokePainter(liveStrokeColor!),
                    ),
                  ),
                ),
              const Positioned(right: 12, top: 52, child: _StickyNote()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 10,
                child: Text(
                  '$page',
                  textAlign: TextAlign.center,
                  style: readerPageNumber,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageContent extends StatelessWidget {
  final bool isTextSelected;

  const _PageContent({required this.isTextSelected});

  static const String _selectedSentence =
      'Time also matters: buyers adjust more over a year than over a week.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Microeconomics Lecture Notes', style: readerRunning),
              Text('Chapter 3', style: readerRunning),
            ],
          ),
          const SizedBox(height: 14),
          const Text('3.2 Price elasticity of demand', style: readerHeading),
          const SizedBox(height: 10),
          const Text.rich(
            TextSpan(
              style: readerBody,
              children: [
                TextSpan(
                  text: 'Price elasticity of demand measures how strongly the '
                      'quantity people buy responds to a change in price.',
                  style: TextStyle(backgroundColor: markerYellow),
                ),
                TextSpan(
                  text: ' When a small price change causes a large change in '
                      'quantity, demand is elastic. When quantity barely '
                      'moves, demand is inelastic.',
                ),
              ],
            ),
          ),
          const _Formula(),
          Text.rich(
            TextSpan(
              style: readerBody,
              children: [
                const TextSpan(
                  text: 'Goods with many close substitutes, such as one brand '
                      'of tea, tend to be elastic. ',
                ),
                const TextSpan(
                  text: 'Necessities with few substitutes, like rice or '
                      'electricity, tend to be inelastic.',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    decorationColor: brandPrimary,
                    decorationThickness: 2,
                  ),
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: _selectedSentence,
                  style: isTextSelected
                      ? const TextStyle(backgroundColor: selectionTint)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text.rich(
            TextSpan(
              style: readerBody,
              children: [
                TextSpan(
                  text: 'Total revenue gives a quick test.',
                  style: TextStyle(backgroundColor: markerGreen),
                ),
                TextSpan(
                  text: ' If a price cut raises total revenue, demand is '
                      'elastic in that range. If revenue falls, demand is '
                      'inelastic. Firms use this test before running a '
                      'discount.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Ed = % change in quantity ÷ % change in price", circled in red pen, with
/// a handwritten "exam!" and an arrow.
class _Formula extends StatelessWidget {
  const _Formula();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 18),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -8,
            right: -8,
            top: -5,
            bottom: -5,
            child: Transform.rotate(
              angle: -2 * math.pi / 180,
              child: const CustomPaint(painter: _OvalPainter()),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: Text.rich(
                TextSpan(
                  style: readerBody.copyWith(fontStyle: FontStyle.italic),
                  children: [
                    const TextSpan(text: 'E'),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Transform.translate(
                        offset: const Offset(0, 3),
                        child: Text(
                          'd',
                          style: readerBody.copyWith(
                            fontStyle: FontStyle.italic,
                            fontSize: 9.5,
                          ),
                        ),
                      ),
                    ),
                    const TextSpan(
                      text: ' = % change in quantity \u00F7 % change in price',
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const Positioned(right: -6, top: -36, child: _InkNote()),
        ],
      ),
    );
  }
}

class _OvalPainter extends CustomPainter {
  const _OvalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = dangerColor;
    canvas.drawOval((Offset.zero & size).deflate(0.9), paint);
  }

  @override
  bool shouldRepaint(_OvalPainter oldDelegate) => false;
}

class _InkNote extends StatelessWidget {
  const _InkNote();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -5 * math.pi / 180,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          CustomPaint(size: Size(30, 22), painter: _InkArrowPainter()),
          SizedBox(width: 2),
          Text('exam!', style: readerInkNote),
        ],
      ),
    );
  }
}

class _InkArrowPainter extends CustomPainter {
  const _InkArrowPainter();

  static final Path _path =
      parseSvgPath('M28 4C20 2 11 8 4 18M4 18l.6-6.5M4 18l6.4-1.6');

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = dangerColor;
    canvas.drawPath(_path, paint);
  }

  @override
  bool shouldRepaint(_InkArrowPainter oldDelegate) => false;
}

class _LiveStrokePainter extends CustomPainter {
  final Color color;

  const _LiveStrokePainter(this.color);

  // The wavy pen stroke of the design, drawn on a 300 x 30 grid.
  static final Path _path = parseSvgPath(
    'M4 16c18-9 30 7 48 0s30-9 48 0 30 8 48 0 30-8 48 0 30 7 48 0 20-5 50 2',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300, size.height / 30);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawPath(_path, paint);
  }

  @override
  bool shouldRepaint(_LiveStrokePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _StickyNote extends StatelessWidget {
  const _StickyNote();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open sticky note',
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: stickyNote,
          borderRadius: BorderRadius.circular(6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              offset: Offset(0, 4),
              blurRadius: 8,
              spreadRadius: -3,
            ),
          ],
        ),
        child: const SvgIcon(SvgIcons.note, size: 15, color: stickyNoteInk),
      ),
    );
  }
}
