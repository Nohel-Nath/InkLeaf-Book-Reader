import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The four main areas of the app, in the order they appear in the bar.
enum NavTab {
  home('Home', StrokeIcons.home),
  library('Library', StrokeIcons.library),
  explore('Explore', StrokeIcons.globe),
  profile('Profile', StrokeIcons.user);

  final String label;
  final StrokeIcons icon;

  const NavTab(this.label, this.icon);
}

/// Floating white bar with the four main tabs. Only the selected tab shows its
/// label; the others are icons.
class BottomNavBar extends StatelessWidget {
  final NavTab selected;
  final ValueChanged<NavTab> onSelected;

  const BottomNavBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  static const double _itemHeight = 46;
  static const double _itemMinWidth = 46;

  @override
  Widget build(BuildContext context) {
    // 18px below the bar, or the system gesture area if that is taller.
    final bottomGap = math.max(
      dimen_18,
      MediaQuery.paddingOf(context).bottom,
    );

    return Container(
      margin: EdgeInsets.fromLTRB(dimen_14, dimen_0, dimen_14, bottomGap),
      padding: const EdgeInsets.all(dimen_8),
      decoration: BoxDecoration(
        color: surfaceWhite.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(dimen_26),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.35),
            offset: const Offset(0, 12),
            blurRadius: 30,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in NavTab.values)
            _NavItem(
              key: Key('nav_${tab.name}'),
              tab: tab,
              isSelected: tab == selected,
              onTap: () => onSelected(tab),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final NavTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? brandPrimary : inkTertiary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          height: BottomNavBar._itemHeight,
          constraints: const BoxConstraints(
            minWidth: BottomNavBar._itemMinWidth,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isSelected ? dimen_14 : dimen_0,
          ),
          decoration: BoxDecoration(
            color: isSelected ? brandSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(dimen_18),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StrokeIcon(tab.icon, size: 21, color: color),
                if (isSelected) ...[
                  const SizedBox(width: dimen_6),
                  Text(tab.label, style: navLabel),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
