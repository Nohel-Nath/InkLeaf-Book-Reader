import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_tab.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The white rounded switch at the top of Explore: Classic books and
/// Readers' notes. The chosen tab is filled with the brand colour.
class ExploreTabBar extends StatelessWidget {
  final ExploreTab selected;
  final ValueChanged<ExploreTab> onSelected;

  const ExploreTabBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Row(
          children: [
            for (final tab in ExploreTab.values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: tab == selected,
                  child: Material(
                    color: tab == selected
                        ? brandPrimary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(tab),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        child: Text(
                          tab.label,
                          style: chipLabel.copyWith(
                            color:
                                tab == selected ? surfaceWhite : inkSecondary,
                            fontWeight: tab == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
