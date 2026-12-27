import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/presentation/modules/profile/model/reading_mode_label.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Small two-option switch for how pages turn: Swipe or Scroll.
class ReadingModeToggle extends StatelessWidget {
  final ReadingMode selected;
  final ValueChanged<ReadingMode> onChanged;

  const ReadingModeToggle({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: segmentTrack,
        borderRadius: BorderRadius.circular(dimen_12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mode in ReadingMode.values)
            _Segment(
              key: Key('reading_mode_${mode.name}'),
              label: mode.label,
              isSelected: mode == selected,
              onTap: () => onChanged(mode),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: dimen_12,
            vertical: dimen_6,
          ),
          decoration: BoxDecoration(
            color: isSelected ? surfaceWhite : Colors.transparent,
            borderRadius: BorderRadius.circular(dimen_10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: shadowTint.withValues(alpha: 0.2),
                      offset: const Offset(0, 4),
                      blurRadius: 14,
                      spreadRadius: -6,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: isSelected ? segmentLabelSelected : segmentLabel,
          ),
        ),
      ),
    );
  }
}
