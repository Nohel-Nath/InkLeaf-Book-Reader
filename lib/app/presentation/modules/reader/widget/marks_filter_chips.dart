import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/marks_filter.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The row of pills at the top of the Marks and notes screen: All,
/// Highlights, Notes and Drawings, each with how many marks it covers. The
/// chosen one is dark with white text.
class MarksFilterChips extends StatelessWidget {
  final MarksFilter selected;
  final int Function(MarksFilter filter) countOf;
  final ValueChanged<MarksFilter> onSelected;

  const MarksFilterChips({
    required this.selected,
    required this.countOf,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(2, 2, 2, dimen_12),
      child: Row(
        children: [
          for (final filter in MarksFilter.values) ...[
            if (filter != MarksFilter.values.first)
              const SizedBox(width: dimen_8),
            _Chip(
              label: '${filter.label} ${countOf(filter)}',
              isSelected: filter == selected,
              onTap: () => onSelected(filter),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: shadowTint.withValues(alpha: 0.2),
              offset: const Offset(0, 4),
              blurRadius: 14,
              spreadRadius: -6,
            ),
          ],
        ),
        child: Material(
          color: isSelected ? inkPrimary : surfaceWhite,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: dimen_16),
              alignment: Alignment.center,
              child: Text(
                label,
                style: chipLabel.copyWith(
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
