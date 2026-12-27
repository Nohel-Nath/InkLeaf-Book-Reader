import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/color_dot.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// "Colour" and a dot for each colour the reader has used in this book.
/// Tapping a dot narrows the list to that colour; tapping it again shows all.
class MarksColorFilter extends StatelessWidget {
  /// The colours as 0xRRGGBB.
  final List<int> colors;
  final int? selected;
  final ValueChanged<int> onSelected;

  const MarksColorFilter({
    required this.colors,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (colors.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text('Colour', style: readerSliderLabel),
            const SizedBox(width: 10),
            for (final color in colors) ...[
              ColorDot(
                color: Color(0xFF000000 | color),
                size: 22,
                isSelected: color == selected,
                semanticLabel: 'Show only this colour',
                onTap: () => onSelected(color),
              ),
              const SizedBox(width: 10),
            ],
          ],
        ),
      ),
    );
  }
}
