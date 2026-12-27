import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/free_reason_label.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/option_tile.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The "Why is it free to share?" question with its three answers.
class FreeReasonOptions extends StatelessWidget {
  final FreeReason selected;
  final ValueChanged<FreeReason> onSelected;

  const FreeReasonOptions({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Text('Why is it free to share?', style: groupLabel),
        ),
        for (final reason in FreeReason.values)
          OptionTile(
            label: reason.label,
            caption: reason.caption,
            selected: selected == reason,
            onTap: () => onSelected(reason),
          ),
      ],
    );
  }
}
