import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A white rounded card holding a list of rows, with an optional small grey
/// heading above it ("Account", "Reading").
class ProfileGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;

  const ProfileGroup({
    required this.children,
    this.label,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                dimen_6,
                dimen_0,
                dimen_6,
                dimen_8,
              ),
              child: Text(label!, style: groupLabel),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: dimen_4),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: surfaceWhite,
              borderRadius: BorderRadius.circular(dimen_22),
              boxShadow: [
                BoxShadow(
                  color: shadowTint.withValues(alpha: 0.2),
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                  spreadRadius: -6,
                ),
              ],
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}
