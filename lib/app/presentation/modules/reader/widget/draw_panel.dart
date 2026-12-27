import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_mode.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/color_dot.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_panel.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The panel shown in draw mode: the tools, the ink colours with undo, redo
/// and Done, and the size and opacity sliders.
class DrawPanel extends StatelessWidget {
  final DrawTool tool;
  final int inkIndex;
  final double size;
  final double opacity;
  final ValueChanged<DrawTool> onToolSelected;
  final ValueChanged<int> onInkSelected;
  final ValueChanged<double> onSizeChanged;
  final ValueChanged<double> onOpacityChanged;
  final VoidCallback onDone;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;

  const DrawPanel({
    required this.tool,
    required this.inkIndex,
    required this.size,
    required this.opacity,
    required this.onToolSelected,
    required this.onInkSelected,
    required this.onSizeChanged,
    required this.onOpacityChanged,
    required this.onDone,
    this.onUndo,
    this.onRedo,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ReaderPanelFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: lineColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final item in DrawTool.values)
                  _ToolCircle(
                    tool: item,
                    isSelected: item == tool,
                    onTap: () => onToolSelected(item),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
            child: Row(
              children: [
                for (var i = 0; i < inkPalette.length; i++) ...[
                  ColorDot(
                    color: inkPalette[i],
                    size: 20,
                    isSelected: i == inkIndex,
                    semanticLabel: 'Ink colour ${i + 1}',
                    onTap: () => onInkSelected(i),
                  ),
                  const SizedBox(width: 7),
                ],
                const Spacer(),
                Opacity(
                  opacity: onUndo == null ? 0.4 : 1,
                  child: NavCircleButton(
                    size: 30,
                    semanticLabel: 'Undo',
                    onPressed: onUndo,
                    icon: const SvgIcon(
                      SvgIcons.undo,
                      size: 17,
                      color: inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Opacity(
                  opacity: onRedo == null ? 0.4 : 1,
                  child: NavCircleButton(
                    size: 30,
                    semanticLabel: 'Redo',
                    onPressed: onRedo,
                    icon: const SvgIcon(
                      SvgIcons.redo,
                      size: 17,
                      color: inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                _DoneButton(onTap: onDone),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
            child: Row(
              children: [
                Expanded(
                  child: _LabeledSlider(
                    label: '${tool.label} size',
                    value: size,
                    min: 1,
                    max: 12,
                    onChanged: onSizeChanged,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _LabeledSlider(
                    label: 'Opacity',
                    value: opacity,
                    min: 10,
                    max: 100,
                    onChanged: onOpacityChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolCircle extends StatelessWidget {
  final DrawTool tool;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToolCircle({
    required this.tool,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: tool.label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: brandShadowTint.withValues(alpha: 0.9),
                    offset: const Offset(0, 6),
                    blurRadius: 12,
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: isSelected ? brandPrimary : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Center(
                child: SvgIcon(
                  tool.icon,
                  size: 18,
                  color: isSelected ? surfaceWhite : inkSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DoneButton extends StatelessWidget {
  final VoidCallback onTap;

  const _DoneButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: brandPrimary,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: const Text('Done', style: readerDoneLabel),
        ),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, maxLines: 1, style: readerSliderLabel),
        const SizedBox(width: 8),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              activeTrackColor: brandPrimary,
              inactiveTrackColor: progressTrack,
              thumbColor: brandPrimary,
              overlayShape: SliderComponentShape.noOverlay,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
