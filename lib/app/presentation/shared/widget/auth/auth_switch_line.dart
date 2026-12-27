import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Centered line under the main button, such as "New here? Create an account".
class AuthSwitchLine extends StatelessWidget {
  final String prefix;
  final String actionLabel;
  final VoidCallback? onAction;

  const AuthSwitchLine({
    required this.prefix,
    required this.actionLabel,
    this.onAction,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(child: Text('$prefix ', style: noteText)),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Text(actionLabel, style: linkText),
          ),
        ],
      ),
    );
  }
}
