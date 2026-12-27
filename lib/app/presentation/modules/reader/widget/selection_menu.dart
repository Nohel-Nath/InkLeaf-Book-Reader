import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/color_dot.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The floating menu over selected text: four highlighter colours and six
/// actions.
class SelectionMenu extends StatelessWidget {
  final int selectedColorIndex;
  final ValueChanged<int> onColorSelected;
  final VoidCallback onHighlight;
  final VoidCallback onUnderline;
  final VoidCallback onStrike;
  final VoidCallback onNote;
  final VoidCallback onVoice;
  final VoidCallback onCopy;
  final VoidCallback onAskAi;

  const SelectionMenu({
    required this.selectedColorIndex,
    required this.onColorSelected,
    required this.onHighlight,
    required this.onUnderline,
    required this.onStrike,
    required this.onNote,
    required this.onVoice,
    required this.onCopy,
    required this.onAskAi,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73143246),
            offset: Offset(0, 20),
            blurRadius: 40,
            spreadRadius: -14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: lineColor)),
            ),
            child: Row(
              children: [
                for (var i = 0; i < highlightPalette.length; i++) ...[
                  ColorDot(
                    color: highlightPalette[i],
                    isSelected: i == selectedColorIndex,
                    semanticLabel: 'Highlight colour ${i + 1}',
                    onTap: () => onColorSelected(i),
                  ),
                  if (i < highlightPalette.length - 1)
                    const SizedBox(width: 12),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              children: [
                Row(
                  children: [
                    _Action(
                      icon: SvgIcons.marker,
                      label: 'Highlight',
                      onTap: onHighlight,
                    ),
                    _Action(
                      icon: SvgIcons.underline,
                      label: 'Underline',
                      onTap: onUnderline,
                    ),
                    _Action(
                      icon: SvgIcons.strike,
                      label: 'Strike',
                      onTap: onStrike,
                    ),
                    _Action(
                      icon: SvgIcons.note,
                      label: 'Note',
                      onTap: onNote,
                    ),
                  ],
                ),
                Row(
                  children: [
                    _Action(
                      icon: SvgIcons.mic,
                      label: 'Voice',
                      iconColor: dangerColor,
                      onTap: onVoice,
                    ),
                    _Action(
                      icon: SvgIcons.copy,
                      label: 'Copy',
                      onTap: onCopy,
                    ),
                    _Action(
                      icon: SvgIcons.spark,
                      label: 'Ask AI',
                      isAccent: true,
                      onTap: onAskAi,
                    ),
                    // Keeps the three actions the same width as the four above.
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final SvgIcons icon;
  final String label;
  final bool isAccent;

  /// Overrides the icon colour (the Voice action's mic is red).
  final Color? iconColor;
  final VoidCallback onTap;

  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isAccent = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgIcon(
                  icon,
                  size: 19,
                  color: iconColor ?? (isAccent ? brandPrimary : inkPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: readerSelectionLabel.copyWith(
                    color: isAccent ? brandPrimary : inkSecondary,
                    fontWeight: isAccent ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
