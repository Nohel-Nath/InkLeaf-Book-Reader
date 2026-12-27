import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The search box of the Search screen: a magnifier, the text, and a clear (x)
/// button that shows while there is text.
class ReaderSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const ReaderSearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: dimen_46,
      padding: const EdgeInsets.symmetric(horizontal: dimen_16),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_18),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Row(
        children: [
          const StrokeIcon(StrokeIcons.search, size: 18, color: inkTertiary),
          const SizedBox(width: dimen_10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              autofocus: true,
              textInputAction: TextInputAction.search,
              cursorColor: brandPrimary,
              style: searchInput,
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Search in book',
                hintStyle: searchPlaceholder,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return Semantics(
                button: true,
                label: 'Clear search',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClear,
                  child: const Padding(
                    padding: EdgeInsets.only(left: dimen_8),
                    child: Icon(Icons.close, size: 18, color: inkTertiary),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
