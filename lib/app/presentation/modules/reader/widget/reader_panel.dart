import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The white rounded card that holds the reader's controls. Used by both the
/// reading panel and the draw panel.
class ReaderPanelFrame extends StatelessWidget {
  final Widget child;

  const ReaderPanelFrame({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    // 18 px below the card, or the system gesture area if that is taller.
    final bottomGap = math.max(18.0, MediaQuery.paddingOf(context).bottom);
    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, 12, bottomGap),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59281E14),
            offset: Offset(0, 14),
            blurRadius: 30,
            spreadRadius: -14,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Small round button on the panel (previous / next page, undo / redo).
class NavCircleButton extends StatelessWidget {
  final Widget icon;
  final String semanticLabel;
  final double size;
  final VoidCallback? onPressed;

  const NavCircleButton({
    required this.icon,
    required this.semanticLabel,
    this.size = 34,
    this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: navButtonFill,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child:
              SizedBox(width: size, height: size, child: Center(child: icon)),
        ),
      ),
    );
  }
}

/// The panel under the page: previous / slider / page / next, then the tools.
class ReaderPanel extends StatelessWidget {
  final int page;
  final int pageCount;

  /// Zoom in percent.
  final int zoom;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// The seekbar is being dragged to a page (starting at 1).
  final ValueChanged<int>? onPageScrubbed;

  /// The seekbar was let go at a page (starting at 1).
  final ValueChanged<int>? onPageScrubEnd;
  final VoidCallback? onPageTapped;
  final VoidCallback? onPagesTapped;
  final VoidCallback? onMarksTapped;
  final VoidCallback? onDrawTapped;
  final VoidCallback? onZoomTapped;
  final VoidCallback? onAskAiTapped;

  const ReaderPanel({
    required this.page,
    required this.pageCount,
    required this.zoom,
    this.onPrevious,
    this.onNext,
    this.onPageScrubbed,
    this.onPageScrubEnd,
    this.onPageTapped,
    this.onPagesTapped,
    this.onMarksTapped,
    this.onDrawTapped,
    this.onZoomTapped,
    this.onAskAiTapped,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ReaderPanelFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                _DimWhenOff(
                  on: page > 1,
                  child: NavCircleButton(
                    semanticLabel: 'Previous page',
                    onPressed: page > 1 ? onPrevious : null,
                    icon: const StrokeIcon(
                      StrokeIcons.back,
                      size: 18,
                      color: inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PageSlider(
                    page: page,
                    pageCount: pageCount,
                    onScrubbed: onPageScrubbed,
                    onScrubEnd: onPageScrubEnd,
                  ),
                ),
                const SizedBox(width: 10),
                _PagePill(
                  label: '$page / $pageCount',
                  onTap: onPageTapped,
                ),
                const SizedBox(width: 10),
                _DimWhenOff(
                  on: page < pageCount,
                  child: NavCircleButton(
                    semanticLabel: 'Next page',
                    onPressed: page < pageCount ? onNext : null,
                    icon: const StrokeIcon(
                      StrokeIcons.chevronRight,
                      size: 18,
                      color: inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ToolButton(
                icon: SvgIcons.grid,
                label: 'Pages',
                onTap: onPagesTapped,
              ),
              _ToolButton(
                icon: SvgIcons.note,
                label: 'Marks',
                onTap: onMarksTapped,
              ),
              _ToolButton(
                icon: SvgIcons.pen,
                label: 'Draw',
                onTap: onDrawTapped,
              ),
              _ToolButton(
                icon: SvgIcons.zoom,
                label: '$zoom%',
                onTap: onZoomTapped,
              ),
              _AskAiButton(onTap: onAskAiTapped),
            ],
          ),
        ],
      ),
    );
  }
}

/// The seekbar: shows how far through the book the reader is. Dragging it, or
/// tapping the bar, picks a page. [onScrubbed] is called while the thumb
/// moves and [onScrubEnd] once when it is let go.
class _PageSlider extends StatefulWidget {
  final int page;
  final int pageCount;
  final ValueChanged<int>? onScrubbed;
  final ValueChanged<int>? onScrubEnd;

  const _PageSlider({
    required this.page,
    required this.pageCount,
    this.onScrubbed,
    this.onScrubEnd,
  });

  @override
  State<_PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<_PageSlider> {
  static const double _thumbSize = 18;

  /// The page the thumb was last dragged to, while a drag is going on.
  int? _draggedTo;

  /// The page under [dx], a position along the bar.
  int _pageAt(double dx, double width) {
    if (widget.pageCount <= 1) return 1;
    final travel = width - _thumbSize;
    final fraction =
        travel <= 0 ? 0.0 : ((dx - _thumbSize / 2) / travel).clamp(0.0, 1.0);
    return 1 + (fraction * (widget.pageCount - 1)).round();
  }

  void _scrub(double dx, double width) {
    final page = _pageAt(dx, width);
    _draggedTo = page;
    widget.onScrubbed?.call(page);
  }

  void _scrubEnd() {
    final page = _draggedTo;
    _draggedTo = null;
    if (page != null) widget.onScrubEnd?.call(page);
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.pageCount <= 1
        ? 0.0
        : (widget.page - 1) / (widget.pageCount - 1);
    // The touch area is taller than the bar so it is easy to grab.
    return SizedBox(
      height: 34,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // The thumb's centre travels between one thumb radius from each end,
          // so the thumb never overlaps the buttons beside the slider.
          final x =
              _thumbSize / 2 + (width - _thumbSize) * value.clamp(0.0, 1.0);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              _scrub(d.localPosition.dx, width);
              _scrubEnd();
            },
            onHorizontalDragStart: (d) => _scrub(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) => _scrub(d.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _scrubEnd(),
            onHorizontalDragCancel: _scrubEnd,
            child: Center(
              child: SizedBox(
                height: _thumbSize,
                width: width,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 6.5,
                      height: 5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: progressTrack,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 6.5,
                      height: 5,
                      width: x,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: brandCardGradient,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Positioned(
                      left: x - _thumbSize / 2,
                      top: 0,
                      width: _thumbSize,
                      height: _thumbSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: surfaceWhite,
                          shape: BoxShape.circle,
                          border: Border.all(color: brandPrimary, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: shadowTint.withValues(alpha: 0.2),
                              offset: const Offset(0, 4),
                              blurRadius: 14,
                              spreadRadius: -6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Fades a control that cannot be used right now (the Previous button on the
/// first page, the Next button on the last).
class _DimWhenOff extends StatelessWidget {
  final bool on;
  final Widget child;

  const _DimWhenOff({required this.on, required this.child});

  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: on ? 1 : 0.4, child: child);
  }
}

class _PagePill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _PagePill({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Go to a page',
      child: Material(
        color: brandSoft,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(label, maxLines: 1, style: readerPagePill),
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final SvgIcons icon;
  final String label;
  final VoidCallback? onTap;

  const _ToolButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgIcon(icon, size: 20, color: inkSecondary),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: readerToolLabel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AskAiButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _AskAiButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: brandShadowTint.withValues(alpha: 0.8),
            offset: const Offset(0, 8),
            blurRadius: 18,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Material(
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: brandCardGradient),
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              height: 40,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 17,
                      height: 17,
                      child: AppLottie(
                        AppLottieAsset.spark,
                        fallback: SvgIcon(
                          SvgIcons.spark,
                          size: 17,
                          color: surfaceWhite,
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Text('Ask AI', style: readerAskLabel),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
