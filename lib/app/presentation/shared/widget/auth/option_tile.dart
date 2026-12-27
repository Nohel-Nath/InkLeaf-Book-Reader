import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Selectable row with a radio dot, a label and an optional caption. The
/// selected row gets a soft brand fill and a mint outline.
class OptionTile extends StatelessWidget {
  final String label;
  final String? caption;
  final bool selected;
  final VoidCallback? onTap;

  const OptionTile({
    required this.label,
    required this.selected,
    this.caption,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_8),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: Material(
          color: selected ? brandSoft : softSurface,
          borderRadius: BorderRadius.circular(dimen_16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(dimen_14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(dimen_16),
                border: Border.all(
                  color: selected ? brandAccent : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  _RadioDot(selected: selected),
                  const SizedBox(width: dimen_12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: radioLabel),
                        if (caption != null) ...[
                          const SizedBox(height: dimen_1),
                          Text(caption!, style: radioCaption),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool selected;

  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: surfaceWhite,
        border: Border.all(
          color: selected ? brandPrimary : inkTertiary,
          width: selected ? 5 : 1.5,
        ),
      ),
    );
  }
}
