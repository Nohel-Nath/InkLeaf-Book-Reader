import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_tab.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Pills for choosing how Explore is ordered: Newest or Most read. The
/// chosen one is dark with white text.
class ExploreSortChips extends StatelessWidget {
  final ExploreSort selected;
  final ValueChanged<ExploreSort> onSelected;

  const ExploreSortChips({
    required this.selected,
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
          for (final sort in ExploreSort.values) ...[
            if (sort != ExploreSort.values.first)
              const SizedBox(width: dimen_8),
            Semantics(
              button: true,
              selected: sort == selected,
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
                  color: sort == selected ? inkPrimary : surfaceWhite,
                  borderRadius: BorderRadius.circular(999),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelected(sort),
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: dimen_16),
                      alignment: Alignment.center,
                      child: Text(
                        sort.label,
                        style: chipLabel.copyWith(
                          color: sort == selected ? surfaceWhite : inkSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
